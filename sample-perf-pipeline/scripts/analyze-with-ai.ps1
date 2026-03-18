<#
.SYNOPSIS
    comparison.json의 회귀/경고 항목에 대해 Claude API로 원인 분석 및 최적화 제안을 생성합니다.
.DESCRIPTION
    1. results/comparison.json 읽기
    2. 회귀/경고 항목 추출
    3. 각 항목의 소스코드를 src/SampleApi/Services/ 에서 메서드명으로 매칭
    4. Claude API 호출 (항목별 원인분석 + 전체 요약)
    5. AI 분석 결과를 comparison.json에 추가하여 저장
#>
param(
    [string]$ApiKey = $env:ANTHROPIC_API_KEY,
    [string]$Model = "claude-sonnet-4-20250514",
    [int]$MaxTokens = 1500
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CompareFile = Join-Path $ProjectRoot "results/comparison.json"
$ServicesDir = Join-Path $ProjectRoot "src/SampleApi/Services"

Write-Host "========================================" -ForegroundColor Magenta
Write-Host "  AI Performance Analysis" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""

# ── API 키 확인 ──
if (-not $ApiKey) {
    Write-Host "  [SKIP] ANTHROPIC_API_KEY 환경변수가 설정되지 않았습니다." -ForegroundColor Yellow
    Write-Host "  AI 분석을 건너뛰고 기존 comparison.json을 유지합니다." -ForegroundColor Yellow
    Write-Host ""
    exit 0
}

if (-not (Test-Path $CompareFile)) {
    throw "comparison.json not found. Run compare-benchmarks.ps1 first."
}

$data = Get-Content $CompareFile -Raw | ConvertFrom-Json

# ── 벤치마크 메서드명 → 소스코드 파일/메서드 매핑 ──
# 벤치마크 Method 이름에서 실제 서비스 메서드를 찾기 위한 매핑
$methodMapping = @{
    "GetStatus_Slow"       = @{ File = "MonitoringService.cs";   Method = "GetDeviceStatusSlow" }
    "GetStatus_Fast"       = @{ File = "MonitoringService.cs";   Method = "GetDeviceStatusFast" }
    "AggregateStatus_Slow" = @{ File = "MonitoringService.cs";   Method = "AggregateStatusSlow" }
    "AggregateStatus_Fast" = @{ File = "MonitoringService.cs";   Method = "AggregateStatusFast" }
    "Parse_Slow"           = @{ File = "DataParsingService.cs";  Method = "ParseSensorDataSlow" }
    "Parse_Fast"           = @{ File = "DataParsingService.cs";  Method = "ParseSensorDataFast" }
    "ToCsv_Slow"           = @{ File = "DataParsingService.cs";  Method = "ConvertToCsvSlow" }
    "ToCsv_Fast"           = @{ File = "DataParsingService.cs";  Method = "ConvertToCsvFast" }
    "BatchSerializeSlow"   = @{ File = "PublishService.cs";      Method = "BatchSerializeSlow" }
    "BatchSerializeFast"   = @{ File = "PublishService.cs";      Method = "BatchSerializeFast" }
    "Serialize_Slow"       = @{ File = "PublishService.cs";      Method = "SerializeMessageSlow" }
    "Serialize_Fast"       = @{ File = "PublishService.cs";      Method = "SerializeMessageFast" }
    "Filter_Fast"          = @{ File = "PublishService.cs";      Method = "FilterByPriorityFast" }
    "Filter_Slow"          = @{ File = "PublishService.cs";      Method = "FilterByPrioritySlow" }
}

# ── 소스코드에서 메서드 본문 추출 ──
function Extract-MethodSource {
    param([string]$FilePath, [string]$MethodName)

    if (-not (Test-Path $FilePath)) { return "[Source file not found: $FilePath]" }

    $lines = Get-Content $FilePath
    $inMethod = $false
    $braceCount = 0
    $methodLines = @()

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]

        # 메서드 시작 감지: "public ... MethodName("
        if (-not $inMethod -and $line -match "\b$MethodName\s*\(") {
            $inMethod = $true
            # XML doc comment도 포함 (위로 탐색)
            $docStart = $i
            for ($j = $i - 1; $j -ge 0; $j--) {
                if ($lines[$j].Trim().StartsWith("///") -or $lines[$j].Trim().StartsWith("/// <")) {
                    $docStart = $j
                } else {
                    break
                }
            }
            for ($k = $docStart; $k -lt $i; $k++) {
                $methodLines += $lines[$k]
            }
        }

        if ($inMethod) {
            $methodLines += $line
            $braceCount += ($line.ToCharArray() | Where-Object { $_ -eq '{' }).Count
            $braceCount -= ($line.ToCharArray() | Where-Object { $_ -eq '}' }).Count

            if ($braceCount -le 0 -and $methodLines.Count -gt 1) {
                break
            }
        }
    }

    if ($methodLines.Count -eq 0) { return "[Method '$MethodName' not found in source]" }
    return ($methodLines -join "`n")
}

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

        # 응답에서 텍스트 추출
        $text = ($response.content | Where-Object { $_.type -eq "text" } | Select-Object -First 1).text
        return $text
    }
    catch {
        Write-Host "  [ERROR] API call failed: $_" -ForegroundColor Red
        return $null
    }
}

# ── 회귀/경고 항목에 대해 AI 분석 수행 ──
$regressionItems = $data.Comparisons | Where-Object { $_.Verdict -in @("Regression", "Warning") }
$analyzedCount = 0

Write-Host "  Analyzing $($regressionItems.Count) regression/warning items..." -ForegroundColor Cyan
Write-Host ""

foreach ($item in $data.Comparisons) {
    # 회귀/경고가 아닌 항목은 빈 값으로 설정
    if ($item.Verdict -notin @("Regression", "Warning")) {
        $item | Add-Member -NotePropertyName "AIExplanation" -NotePropertyValue "" -Force
        $item | Add-Member -NotePropertyName "AISuggestion" -NotePropertyValue "" -Force
        continue
    }

    $analyzedCount++
    Write-Host "  [$analyzedCount/$($regressionItems.Count)] $($item.Method) ($($item.Verdict))..." -ForegroundColor White -NoNewline

    # 소스코드 찾기
    $sourceCode = "[No source mapping available]"
    if ($methodMapping.ContainsKey($item.Method)) {
        $mapping = $methodMapping[$item.Method]
        $filePath = Join-Path $ServicesDir $mapping.File
        $sourceCode = Extract-MethodSource -FilePath $filePath -MethodName $mapping.Method
    }

    # 프롬프트 구성
    $prompt = @"
당신은 .NET 성능 분석 전문가입니다.

아래 벤치마크에서 성능 회귀가 감지되었습니다:
- 메서드: $($item.Method)
- 파라미터: $($item.Parameters)
- 시간 변화: $($item.BaselineMeanNs) ns → $($item.CurrentMeanNs) ns (+$($item.MeanChangePercent)%)
- 메모리 변화: $($item.BaselineAllocatedBytes) B → $($item.CurrentAllocatedBytes) B (+$($item.MemoryChangePercent)%)

해당 메서드의 소스코드:
``````csharp
$sourceCode
``````

다음을 JSON으로만 응답하세요 (다른 텍스트 없이 순수 JSON만):
{
  "explanation": "이 회귀가 발생한 기술적 원인 (2-3문장, 한국어)",
  "suggestion": "구체적인 최적화 방법 (코드 예시 포함, 한국어)",
  "severity": "high|medium|low"
}
"@

    $response = Invoke-ClaudeApi -Prompt $prompt

    if ($response) {
        try {
            # JSON 블록 추출 (```json ... ``` 또는 순수 JSON)
            $jsonText = $response
            if ($jsonText -match '(?s)\{.*\}') {
                $jsonText = $Matches[0]
            }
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
    TotalBenchmarks = $data.Summary.TotalBenchmarks
    Regressions = $data.Summary.Regressions
    Warnings = $data.Summary.Warnings
    Improvements = $data.Summary.Improvements
    Normal = $data.Summary.Normal
    RegressionDetails = @($regressionItems | ForEach-Object {
        @{
            Method = $_.Method
            TimeChange = "$($_.MeanChangePercent)%"
            MemChange = "$($_.MemoryChangePercent)%"
            Verdict = $_.Verdict
        }
    })
} | ConvertTo-Json -Depth 5

$summaryPrompt = @"
아래 .NET 벤치마크 비교 결과를 한 문단(3-5문장)으로 요약하세요.

$summaryData

형식: 회귀 원인 패턴, 가장 심각한 항목, 전체적인 성능 방향성을 포함하세요.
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
Write-Host "  Run generate-report.ps1 to see AI insights in the HTML report." -ForegroundColor Cyan
