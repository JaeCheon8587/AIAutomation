<#
.SYNOPSIS
    baseline과 current API Test 결과를 비교합니다.
.DESCRIPTION
    Newman JSON 결과에서 엔드포인트별 responseTime, statusCode, assertion 결과를 파싱하여 비교합니다.

    임계값:
    - assertion 실패 → Regression
    - 응답시간 +20% → Regression, +10% → Warning
    - 새로운 에러 코드 → Regression
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BaselineDir = Join-Path $ProjectRoot "results/api-baseline"
$CurrentDir = Join-Path $ProjectRoot "results/api-current"
$CompareOutput = Join-Path $ProjectRoot "results/api-comparison.json"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  API Test 비교 분석" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ── Newman JSON 파싱 함수 ──
function Parse-NewmanResults($filePath) {
    if (-not (Test-Path $filePath)) { return @{} }
    $json = Get-Content $filePath -Raw | ConvertFrom-Json
    $results = @{}

    foreach ($execution in $json.run.executions) {
        $itemName = $execution.item.name
        $requestUrl = ""
        $requestMethod = ""
        if ($execution.request) {
            $requestMethod = $execution.request.method
            $requestUrl = $execution.request.url.ToString()
        }

        $responseCode = 0
        $responseTime = 0
        $responseSize = 0
        if ($execution.response) {
            $responseCode = $execution.response.code
            $responseTime = $execution.response.responseTime
            $responseSize = $execution.response.responseSize
        }

        # Assertion 결과
        $totalAssertions = 0
        $passedAssertions = 0
        $failedAssertions = 0
        $failedAssertionNames = @()

        if ($execution.assertions) {
            $totalAssertions = $execution.assertions.Count
            foreach ($assertion in $execution.assertions) {
                if ($assertion.error) {
                    $failedAssertions++
                    $failedAssertionNames += $assertion.assertion
                }
                else {
                    $passedAssertions++
                }
            }
        }

        $results[$itemName] = @{
            Name = $itemName
            RequestMethod = $requestMethod
            RequestUrl = $requestUrl
            ResponseCode = $responseCode
            ResponseTimeMs = $responseTime
            ResponseSizeBytes = $responseSize
            TotalAssertions = $totalAssertions
            PassedAssertions = $passedAssertions
            FailedAssertions = $failedAssertions
            FailedAssertionNames = $failedAssertionNames
        }
    }
    return $results
}

# ── 파일 검증 ──
$baselineFile = Join-Path $BaselineDir "newman-results.json"
$currentFile = Join-Path $CurrentDir "newman-results.json"

if (-not (Test-Path $baselineFile)) { throw "baseline Newman 결과가 없습니다. run-api-baseline.ps1 을 먼저 실행하세요." }
if (-not (Test-Path $currentFile)) { throw "current Newman 결과가 없습니다. run-api-current.ps1 을 먼저 실행하세요." }

# ── 파싱 ──
Write-Host "  Newman 결과 파싱 중..." -ForegroundColor White
$baselineResults = Parse-NewmanResults $baselineFile
$currentResults = Parse-NewmanResults $currentFile

# ── 비교 수행 ──
$comparisons = @()
$regressionCount = 0
$warningCount = 0
$improvementCount = 0
$normalCount = 0

$allEndpoints = @($baselineResults.Keys) + @($currentResults.Keys) | Select-Object -Unique

foreach ($endpoint in $allEndpoints) {
    $base = $baselineResults[$endpoint]
    $curr = $currentResults[$endpoint]

    if (-not $base -or -not $curr) {
        $verdict = "Warning"
        $warningCount++
        $comparisons += @{
            Method = $endpoint
            Parameters = if ($curr) { "$($curr.RequestMethod) $($curr.RequestUrl)" } elseif ($base) { "$($base.RequestMethod) $($base.RequestUrl)" } else { "" }
            BaselineResponseCode = if ($base) { $base.ResponseCode } else { 0 }
            CurrentResponseCode = if ($curr) { $curr.ResponseCode } else { 0 }
            BaselineResponseTimeMs = if ($base) { $base.ResponseTimeMs } else { 0 }
            CurrentResponseTimeMs = if ($curr) { $curr.ResponseTimeMs } else { 0 }
            ResponseTimeChangePercent = 0
            BaselineAssertionsPassed = if ($base) { $base.PassedAssertions } else { 0 }
            CurrentAssertionsPassed = if ($curr) { $curr.PassedAssertions } else { 0 }
            BaselineAssertionsFailed = if ($base) { $base.FailedAssertions } else { 0 }
            CurrentAssertionsFailed = if ($curr) { $curr.FailedAssertions } else { 0 }
            FailedAssertionNames = @()
            ErrorMessage = if (-not $curr) { "엔드포인트가 current에서 사라짐" } else { "새로운 엔드포인트" }
            Verdict = $verdict
        }
        Write-Host "[! ] $endpoint  (endpoint mismatch)" -ForegroundColor Yellow
        continue
    }

    $verdict = "Normal"

    # 응답시간 변화율
    $timeChange = 0
    if ($base.ResponseTimeMs -gt 0) {
        $timeChange = (($curr.ResponseTimeMs - $base.ResponseTimeMs) / $base.ResponseTimeMs) * 100
    }

    # 판정 로직
    $errorMsg = ""

    # 1. 새로운 assertion 실패
    if ($curr.FailedAssertions -gt 0 -and $base.FailedAssertions -eq 0) {
        $verdict = "Regression"
        $regressionCount++
        $errorMsg = "새로운 assertion 실패: $($curr.FailedAssertionNames -join ', ')"
    }
    # 2. 새로운 에러 코드
    elseif ($curr.ResponseCode -ge 400 -and $base.ResponseCode -lt 400) {
        $verdict = "Regression"
        $regressionCount++
        $errorMsg = "HTTP $($base.ResponseCode) -> $($curr.ResponseCode)"
    }
    # 3. 응답시간 +20%
    elseif ($timeChange -gt 20) {
        $verdict = "Regression"
        $regressionCount++
        $errorMsg = "응답시간 +$([math]::Round($timeChange,1))% 증가"
    }
    # 4. 응답시간 +10%
    elseif ($timeChange -gt 10) {
        $verdict = "Warning"
        $warningCount++
        $errorMsg = "응답시간 +$([math]::Round($timeChange,1))% 증가"
    }
    # 5. 개선
    elseif ($curr.FailedAssertions -lt $base.FailedAssertions -or $timeChange -lt -10) {
        $verdict = "Improvement"
        $improvementCount++
    }
    else {
        $normalCount++
    }

    $comparisons += @{
        Method = $endpoint
        Parameters = "$($curr.RequestMethod) $($curr.RequestUrl)"
        BaselineResponseCode = $base.ResponseCode
        CurrentResponseCode = $curr.ResponseCode
        BaselineResponseTimeMs = $base.ResponseTimeMs
        CurrentResponseTimeMs = $curr.ResponseTimeMs
        ResponseTimeChangePercent = [math]::Round($timeChange, 2)
        BaselineAssertionsPassed = $base.PassedAssertions
        CurrentAssertionsPassed = $curr.PassedAssertions
        BaselineAssertionsFailed = $base.FailedAssertions
        CurrentAssertionsFailed = $curr.FailedAssertions
        FailedAssertionNames = $curr.FailedAssertionNames
        ErrorMessage = $errorMsg
        Verdict = $verdict
    }

    # 콘솔 출력
    $color = switch ($verdict) {
        "Regression"  { "Red" }
        "Warning"     { "Yellow" }
        "Improvement" { "Green" }
        default       { "Gray" }
    }
    $symbol = switch ($verdict) {
        "Regression"  { "[!!]" }
        "Warning"     { "[! ]" }
        "Improvement" { "[OK]" }
        default       { "[  ]" }
    }
    $timeFmt = if ($timeChange -ge 0) { "+$([math]::Round($timeChange,1))%" } else { "$([math]::Round($timeChange,1))%" }
    Write-Host "$symbol $endpoint  HTTP:$($curr.ResponseCode)  Time:$timeFmt  Assert:$($curr.PassedAssertions)/$($curr.TotalAssertions)" -ForegroundColor $color
}

# ── 요약 ──
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  요약" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  회귀 (Regression) : $regressionCount" -ForegroundColor Red
Write-Host "  경고 (Warning)    : $warningCount" -ForegroundColor Yellow
Write-Host "  개선 (Improvement): $improvementCount" -ForegroundColor Green
Write-Host "  정상 (Normal)     : $normalCount" -ForegroundColor Gray
Write-Host ""

# ── JSON 저장 ──
$output = @{
    Timestamp = (Get-Date -Format "o")
    TestType = "ApiTest"
    Summary = @{
        TotalEndpoints = $comparisons.Count
        Regressions = $regressionCount
        Warnings = $warningCount
        Improvements = $improvementCount
        Normal = $normalCount
    }
    Thresholds = @{
        ResponseTimeWarningPercent = 10
        ResponseTimeRegressionPercent = 20
    }
    Comparisons = $comparisons
}

$output | ConvertTo-Json -Depth 10 | Set-Content $CompareOutput -Encoding UTF8

Write-Host "  비교 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $CompareOutput" -ForegroundColor White
Write-Host ""

if ($regressionCount -gt 0) {
    Write-Host "  ** API 테스트 회귀가 감지되었습니다! **" -ForegroundColor Red
    exit 1
}
