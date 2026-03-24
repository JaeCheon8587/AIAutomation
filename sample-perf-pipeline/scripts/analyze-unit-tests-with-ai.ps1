<#
.SYNOPSIS
    unit-comparison.json의 회귀/경고 항목에 대해 Claude API로 원인 분석을 수행합니다.
.DESCRIPTION
    1. results/unit-comparison.json 읽기
    2. 회귀/경고 항목 추출
    3. 실패 테스트 → 스택트레이스 + 테스트 소스코드 → Claude API → RCA
    4. 실행시간 회귀 → 테스트 코드 + 대상 소스코드 → Claude API → 원인 분석
    5. 전체 요약 생성
    6. AI 분석 결과를 unit-comparison.json에 추가
#>
param(
    [string]$ApiKey = $env:ANTHROPIC_API_KEY,
    [string]$Model = "claude-sonnet-4-20250514",
    [int]$MaxTokens = 1500
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CompareFile = Join-Path $ProjectRoot "results/unit-comparison.json"
$TestsDir = Join-Path $ProjectRoot "tests/SampleApi.Tests"
$ServicesDir = Join-Path $ProjectRoot "src/SampleApi/Services"

Write-Host "========================================" -ForegroundColor Magenta
Write-Host "  AI Unit Test Analysis" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""

# ── API 키 확인 ──
if (-not $ApiKey) {
    Write-Host "  [SKIP] ANTHROPIC_API_KEY 환경변수가 설정되지 않았습니다." -ForegroundColor Yellow
    Write-Host "  AI 분석을 건너뛰고 기존 unit-comparison.json을 유지합니다." -ForegroundColor Yellow
    Write-Host ""
    exit 0
}

if (-not (Test-Path $CompareFile)) {
    throw "unit-comparison.json not found. Run compare-unit-tests.ps1 first."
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

# ── 소스코드에서 메서드/클래스 추출 ──
function Find-TestSource {
    param([string]$TestName)

    # 테스트 이름 패턴: Namespace.Class.MethodName
    $parts = $TestName.Split(".")
    $methodName = $parts[-1]
    # 괄호 이전 부분만 추출 (Theory 파라미터 등)
    if ($methodName.Contains("(")) { $methodName = $methodName.Substring(0, $methodName.IndexOf("(")) }

    $testFiles = Get-ChildItem $TestsDir -Filter "*Tests.cs" -Recurse
    foreach ($file in $testFiles) {
        $content = Get-Content $file.FullName -Raw
        if ($content -match $methodName) {
            return @{
                FilePath = $file.FullName
                Content = $content
                MethodName = $methodName
            }
        }
    }
    return $null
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

    # 소스코드 찾기
    $testSource = Find-TestSource -TestName $item.Method
    $sourceSnippet = if ($testSource) { $testSource.Content.Substring(0, [math]::Min(2000, $testSource.Content.Length)) } else { "[Test source not found]" }

    $errorInfo = ""
    if ($item.ErrorMessage) { $errorInfo = "에러 메시지: $($item.ErrorMessage)`n스택 트레이스: $($item.StackTrace)" }

    # 프롬프트 구성
    if ($item.CurrentOutcome -eq "Failed") {
        $prompt = @"
당신은 .NET Unit Test 분석 전문가입니다.

아래 테스트가 실패했습니다:
- 테스트: $($item.Method)
- Baseline 상태: $($item.BaselineOutcome) → Current 상태: $($item.CurrentOutcome)
- 실행 시간: $($item.BaselineDurationMs)ms → $($item.CurrentDurationMs)ms

$errorInfo

테스트 소스코드 (일부):
``````csharp
$sourceSnippet
``````

다음을 JSON으로만 응답하세요 (다른 텍스트 없이 순수 JSON만):
{
  "explanation": "이 테스트 실패의 기술적 원인 (2-3문장, 한국어)",
  "suggestion": "구체적인 해결 방법 (한국어)",
  "severity": "high|medium|low"
}
"@
    }
    else {
        $prompt = @"
당신은 .NET Unit Test 성능 분석 전문가입니다.

아래 테스트에서 실행 시간 변화가 감지되었습니다:
- 테스트: $($item.Method)
- 실행 시간: $($item.BaselineDurationMs)ms → $($item.CurrentDurationMs)ms (+$($item.DurationChangePercent)%)

테스트 소스코드 (일부):
``````csharp
$sourceSnippet
``````

다음을 JSON으로만 응답하세요 (다른 텍스트 없이 순수 JSON만):
{
  "explanation": "이 실행시간 변화의 기술적 원인 (2-3문장, 한국어)",
  "suggestion": "최적화 방법 또는 노이즈 여부 판단 (한국어)",
  "severity": "high|medium|low"
}
"@
    }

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

$coverageInfo = ""
if ($data.Coverage) {
    $coverageInfo = "커버리지: $($data.Coverage.BaselineLineRate)% → $($data.Coverage.CurrentLineRate)% ($($data.Coverage.LineRateChange)%p 변화)"
}

$summaryData = @{
    TotalTests = $data.Summary.TotalTests
    Regressions = $data.Summary.Regressions
    Warnings = $data.Summary.Warnings
    Improvements = $data.Summary.Improvements
    Normal = $data.Summary.Normal
    Coverage = $coverageInfo
    RegressionDetails = @($regressionItems | ForEach-Object {
        @{
            Test = $_.Method
            BaselineOutcome = $_.BaselineOutcome
            CurrentOutcome = $_.CurrentOutcome
            DurationChange = "$($_.DurationChangePercent)%"
            Verdict = $_.Verdict
        }
    })
} | ConvertTo-Json -Depth 5

$summaryPrompt = @"
아래 .NET Unit Test 비교 결과를 한 문단(3-5문장)으로 요약하세요.

$summaryData

형식: 통과율, 주요 실패 패턴, 커버리지 변화, 전체 품질 방향성을 포함하세요.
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
