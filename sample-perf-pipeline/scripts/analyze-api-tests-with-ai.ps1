<#
.SYNOPSIS
    api-comparison.json의 회귀/경고 항목에 대해 Claude API로 원인 분석을 수행합니다.
.DESCRIPTION
    1. results/api-comparison.json 읽기
    2. 회귀/경고 항목 추출
    3. 실패 엔드포인트 → 요청/응답 정보 + 핸들러 코드 → Claude API → RCA
    4. 응답시간 회귀 → 타이밍 데이터 + 소스코드 → Claude API → 병목 분석
    5. 전체 요약: API 상태 종합, 에러 패턴
    6. AI 분석 결과를 api-comparison.json에 추가
#>
param(
    [string]$ApiKey = $env:ANTHROPIC_API_KEY,
    [string]$Model = "claude-sonnet-4-20250514",
    [int]$MaxTokens = 1500
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CompareFile = Join-Path $ProjectRoot "results/api-comparison.json"
$ProgramCs = Join-Path $ProjectRoot "src/SampleApi/Program.cs"
$ServicesDir = Join-Path $ProjectRoot "src/SampleApi/Services"

Write-Host "========================================" -ForegroundColor Magenta
Write-Host "  AI API Test Analysis" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""

# ── API 키 확인 ──
if (-not $ApiKey) {
    Write-Host "  [SKIP] ANTHROPIC_API_KEY 환경변수가 설정되지 않았습니다." -ForegroundColor Yellow
    Write-Host "  AI 분석을 건너뛰고 기존 api-comparison.json을 유지합니다." -ForegroundColor Yellow
    Write-Host ""
    exit 0
}

if (-not (Test-Path $CompareFile)) {
    throw "api-comparison.json not found. Run compare-api-tests.ps1 first."
}

$data = Get-Content $CompareFile -Raw | ConvertFrom-Json

# ── Claude API 호출 함수 ──
function Invoke-ClaudeApi {
    param([string]$Prompt)

    $body = @{
        model = $Model
        max_tokens = $MaxTokens
        messages = @(
            @{ role = "user"; content = $Prompt }
        )
    } | ConvertTo-Json -Depth 10

    $headers = @{
        "x-api-key"         = $ApiKey
        "anthropic-version" = "2023-06-01"
        "content-type"      = "application/json"
    }

    try {
        $response = Invoke-RestMethod -Uri "https://api.anthropic.com/v1/messages" `
            -Method Post -Headers $headers -Body $body -TimeoutSec 60
        $text = ($response.content | Where-Object { $_.type -eq "text" } | Select-Object -First 1).text
        return $text
    }
    catch {
        Write-Host "  [ERROR] API call failed: $_" -ForegroundColor Red
        return $null
    }
}

# ── 엔드포인트 소스코드 추출 ──
function Get-EndpointSource {
    param([string]$EndpointName)

    # Program.cs에서 엔드포인트 핸들러 가져오기
    $programSource = ""
    if (Test-Path $ProgramCs) {
        $programSource = Get-Content $ProgramCs -Raw
    }

    # 서비스 코드도 가져오기
    $serviceSource = ""
    $serviceFiles = Get-ChildItem $ServicesDir -Filter "*.cs" -ErrorAction SilentlyContinue
    foreach ($file in $serviceFiles) {
        $content = Get-Content $file.FullName -Raw
        # 엔드포인트 이름에서 서비스 관련 키워드 매칭
        if ($EndpointName -match "Monitoring" -and $file.Name -eq "MonitoringService.cs") {
            $serviceSource = $content
        }
        elseif ($EndpointName -match "Data|Parse|CSV" -and $file.Name -eq "DataParsingService.cs") {
            $serviceSource = $content
        }
        elseif ($EndpointName -match "Publish|Serialize|Batch|Filter" -and $file.Name -eq "PublishService.cs") {
            $serviceSource = $content
        }
    }

    $combined = "// Program.cs (엔드포인트 핸들러)`n$programSource"
    if ($serviceSource) {
        $combined += "`n`n// Service Code`n$serviceSource"
    }

    # 너무 길면 자르기
    if ($combined.Length -gt 3000) {
        $combined = $combined.Substring(0, 3000) + "`n// ... (truncated)"
    }

    return $combined
}

# ── 회귀/경고 항목에 대해 AI 분석 수행 ──
$regressionItems = $data.Comparisons | Where-Object { $_.Verdict -in @("Regression", "Warning") }
$analyzedCount = 0

Write-Host "  Analyzing $($regressionItems.Count) regression/warning items..." -ForegroundColor Cyan
Write-Host ""

foreach ($item in $data.Comparisons) {
    if ($item.Verdict -notin @("Regression", "Warning")) {
        $item | Add-Member -NotePropertyName "AIExplanation" -NotePropertyValue "" -Force
        $item | Add-Member -NotePropertyName "AISuggestion" -NotePropertyValue "" -Force
        continue
    }

    $analyzedCount++
    Write-Host "  [$analyzedCount/$($regressionItems.Count)] $($item.Method) ($($item.Verdict))..." -ForegroundColor White -NoNewline

    $sourceCode = Get-EndpointSource -EndpointName $item.Method

    $failedAssertions = ""
    if ($item.FailedAssertionNames -and $item.FailedAssertionNames.Count -gt 0) {
        $failedAssertions = "실패한 Assertions: $($item.FailedAssertionNames -join ', ')"
    }

    $prompt = @"
당신은 .NET API 테스트 분석 전문가입니다.

아래 API 엔드포인트 테스트에서 문제가 감지되었습니다:
- 엔드포인트: $($item.Method)
- 요청: $($item.Parameters)
- HTTP 상태: $($item.BaselineResponseCode) → $($item.CurrentResponseCode)
- 응답시간: $($item.BaselineResponseTimeMs)ms → $($item.CurrentResponseTimeMs)ms (+$($item.ResponseTimeChangePercent)%)
- Assertions: 통과 $($item.CurrentAssertionsPassed), 실패 $($item.CurrentAssertionsFailed)
$failedAssertions
$(if ($item.ErrorMessage) { "에러: $($item.ErrorMessage)" })

관련 소스코드:
``````csharp
$sourceCode
``````

다음을 JSON으로만 응답하세요 (다른 텍스트 없이 순수 JSON만):
{
  "explanation": "이 API 테스트 문제의 기술적 원인 (2-3문장, 한국어)",
  "suggestion": "구체적인 해결 방법 또는 개선 방안 (한국어)",
  "severity": "high|medium|low"
}
"@

    $response = Invoke-ClaudeApi -Prompt $prompt

    if ($response) {
        try {
            $jsonText = $response
            if ($jsonText -match '(?s)\{.*\}') { $jsonText = $Matches[0] }
            $parsed = $jsonText | ConvertFrom-Json

            $item | Add-Member -NotePropertyName "AIExplanation" -NotePropertyValue $parsed.explanation -Force
            $item | Add-Member -NotePropertyName "AISuggestion" -NotePropertyValue $parsed.suggestion -Force
            Write-Host " Done" -ForegroundColor Green
        }
        catch {
            Write-Host " Parse error" -ForegroundColor Yellow
            $item | Add-Member -NotePropertyName "AIExplanation" -NotePropertyValue $response -Force
            $item | Add-Member -NotePropertyName "AISuggestion" -NotePropertyValue "" -Force
        }
    }
    else {
        Write-Host " Failed" -ForegroundColor Red
        $item | Add-Member -NotePropertyName "AIExplanation" -NotePropertyValue "" -Force
        $item | Add-Member -NotePropertyName "AISuggestion" -NotePropertyValue "" -Force
    }
}

# ── 전체 요약 생성 ──
Write-Host ""
Write-Host "  Generating overall summary..." -ForegroundColor Cyan -NoNewline

$summaryData = @{
    TotalEndpoints = $data.Summary.TotalEndpoints
    Regressions = $data.Summary.Regressions
    Warnings = $data.Summary.Warnings
    Improvements = $data.Summary.Improvements
    Normal = $data.Summary.Normal
    RegressionDetails = @($regressionItems | ForEach-Object {
        @{
            Endpoint = $_.Method
            StatusCode = "$($_.BaselineResponseCode)->$($_.CurrentResponseCode)"
            TimeChange = "$($_.ResponseTimeChangePercent)%"
            Verdict = $_.Verdict
        }
    })
} | ConvertTo-Json -Depth 5

$summaryPrompt = @"
아래 API 테스트 비교 결과를 한 문단(3-5문장)으로 요약하세요.

$summaryData

형식: API 상태 종합, 에러 패턴, 응답시간 변화 추세, 보안 힌트를 포함하세요.
순수 텍스트로만 응답하세요 (마크다운이나 JSON 없이).
"@

$summaryResponse = Invoke-ClaudeApi -Prompt $summaryPrompt

if ($summaryResponse) {
    $data | Add-Member -NotePropertyName "AISummary" -NotePropertyValue $summaryResponse.Trim() -Force
    Write-Host " Done" -ForegroundColor Green
}
else {
    $data | Add-Member -NotePropertyName "AISummary" -NotePropertyValue "" -Force
    Write-Host " Failed" -ForegroundColor Red
}

# ── 결과 저장 ──
$data | ConvertTo-Json -Depth 10 | Set-Content $CompareFile -Encoding UTF8

Write-Host ""
Write-Host "  AI analysis complete!" -ForegroundColor Green
Write-Host "  Updated: $CompareFile" -ForegroundColor White
Write-Host "  Items analyzed: $analyzedCount" -ForegroundColor White
Write-Host ""
