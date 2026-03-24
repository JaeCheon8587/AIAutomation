<#
.SYNOPSIS
    baseline과 current Unit Test 결과를 비교합니다.
.DESCRIPTION
    TRX XML에서 테스트별 outcome/duration을 추출하고,
    Cobertura XML에서 커버리지를 추출하여 비교합니다.

    임계값:
    - 새로 실패한 테스트 → Regression
    - 실행 시간 +20% → Warning
    - 커버리지 하락 -3% → Warning
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BaselineDir = Join-Path $ProjectRoot "results/unit-baseline"
$CurrentDir = Join-Path $ProjectRoot "results/unit-current"
$CompareOutput = Join-Path $ProjectRoot "results/unit-comparison.json"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Unit Test 비교 분석" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ── TRX 파싱 함수 ──
function Parse-TrxFile($filePath) {
    if (-not (Test-Path $filePath)) { return @{} }
    [xml]$trx = Get-Content $filePath
    $ns = @{ t = "http://microsoft.com/schemas/VisualStudio/TeamTest/2010" }
    $results = @{}

    $unitResults = Select-Xml -Xml $trx -XPath "//t:UnitTestResult" -Namespace $ns
    foreach ($node in $unitResults) {
        $el = $node.Node
        $testName = $el.testName
        $outcome = $el.outcome
        $duration = "00:00:00"
        if ($el.duration) { $duration = $el.duration }

        # duration을 밀리초로 변환
        $ts = [TimeSpan]::Zero
        try { $ts = [TimeSpan]::Parse($duration) } catch {}
        $durationMs = $ts.TotalMilliseconds

        $errorMessage = ""
        $stackTrace = ""
        if ($el.Output -and $el.Output.ErrorInfo) {
            if ($el.Output.ErrorInfo.Message) { $errorMessage = $el.Output.ErrorInfo.Message }
            if ($el.Output.ErrorInfo.StackTrace) { $stackTrace = $el.Output.ErrorInfo.StackTrace }
        }

        $results[$testName] = @{
            TestName = $testName
            Outcome = $outcome
            DurationMs = [math]::Round($durationMs, 2)
            ErrorMessage = $errorMessage
            StackTrace = $stackTrace
        }
    }
    return $results
}

# ── Cobertura 파싱 함수 ──
function Parse-CoberturaFile($filePath) {
    if (-not (Test-Path $filePath)) { return $null }
    [xml]$cob = Get-Content $filePath
    $lineRate = 0
    $branchRate = 0
    if ($cob.coverage) {
        if ($cob.coverage.'line-rate') {
            $lineRate = [double]$cob.coverage.'line-rate' * 100
        }
        if ($cob.coverage.'branch-rate') {
            $branchRate = [double]$cob.coverage.'branch-rate' * 100
        }
    }
    return @{
        LineRate = [math]::Round($lineRate, 2)
        BranchRate = [math]::Round($branchRate, 2)
    }
}

# ── 파일 검증 ──
$baselineTrx = Join-Path $BaselineDir "results.trx"
$currentTrx = Join-Path $CurrentDir "results.trx"

if (-not (Test-Path $baselineTrx)) { throw "baseline TRX 파일이 없습니다. run-unit-baseline.ps1 을 먼저 실행하세요." }
if (-not (Test-Path $currentTrx)) { throw "current TRX 파일이 없습니다. run-unit-current.ps1 을 먼저 실행하세요." }

# ── 파싱 ──
Write-Host "  TRX 파일 파싱 중..." -ForegroundColor White
$baselineResults = Parse-TrxFile $baselineTrx
$currentResults = Parse-TrxFile $currentTrx

$baselineCoverage = Parse-CoberturaFile (Join-Path $BaselineDir "coverage.cobertura.xml")
$currentCoverage = Parse-CoberturaFile (Join-Path $CurrentDir "coverage.cobertura.xml")

# ── 비교 수행 ──
$comparisons = @()
$regressionCount = 0
$warningCount = 0
$improvementCount = 0
$normalCount = 0

# 모든 테스트 이름 합집합
$allTestNames = @($baselineResults.Keys) + @($currentResults.Keys) | Select-Object -Unique

foreach ($testName in $allTestNames) {
    $base = $baselineResults[$testName]
    $curr = $currentResults[$testName]

    $verdict = "Normal"
    $baseOutcome = if ($base) { $base.Outcome } else { "NotFound" }
    $currOutcome = if ($curr) { $curr.Outcome } else { "NotFound" }
    $baseDuration = if ($base) { $base.DurationMs } else { 0 }
    $currDuration = if ($curr) { $curr.DurationMs } else { 0 }
    $durationChange = 0
    if ($baseDuration -gt 0) {
        $durationChange = (($currDuration - $baseDuration) / $baseDuration) * 100
    }

    $errorMessage = ""
    $stackTrace = ""
    if ($curr -and $curr.ErrorMessage) { $errorMessage = $curr.ErrorMessage }
    if ($curr -and $curr.StackTrace) { $stackTrace = $curr.StackTrace }

    # 판정 로직
    if ($currOutcome -eq "Failed" -and $baseOutcome -ne "Failed") {
        $verdict = "Regression"
        $regressionCount++
    }
    elseif ($currOutcome -eq "NotFound") {
        $verdict = "Warning"
        $warningCount++
    }
    elseif ($durationChange -gt 20) {
        $verdict = "Warning"
        $warningCount++
    }
    elseif ($currOutcome -eq "Passed" -and $baseOutcome -eq "Failed") {
        $verdict = "Improvement"
        $improvementCount++
    }
    elseif ($durationChange -lt -20) {
        $verdict = "Improvement"
        $improvementCount++
    }
    else {
        $normalCount++
    }

    $comparisons += @{
        Method = $testName
        Parameters = ""
        BaselineOutcome = $baseOutcome
        CurrentOutcome = $currOutcome
        BaselineDurationMs = $baseDuration
        CurrentDurationMs = $currDuration
        DurationChangePercent = [math]::Round($durationChange, 2)
        ErrorMessage = $errorMessage
        StackTrace = $stackTrace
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
    $durFmt = if ($durationChange -ge 0) { "+$([math]::Round($durationChange,1))%" } else { "$([math]::Round($durationChange,1))%" }
    Write-Host "$symbol $testName  $baseOutcome->$currOutcome  Duration: $durFmt" -ForegroundColor $color
}

# ── 커버리지 비교 ──
$coverageComparison = $null
if ($baselineCoverage -and $currentCoverage) {
    $lineDiff = $currentCoverage.LineRate - $baselineCoverage.LineRate
    $coverageVerdict = "Normal"
    if ($lineDiff -lt -3) {
        $coverageVerdict = "Warning"
        $warningCount++
    }
    elseif ($lineDiff -gt 3) {
        $coverageVerdict = "Improvement"
    }

    $coverageComparison = @{
        BaselineLineRate = $baselineCoverage.LineRate
        CurrentLineRate = $currentCoverage.LineRate
        LineRateChange = [math]::Round($lineDiff, 2)
        BaselineBranchRate = $baselineCoverage.BranchRate
        CurrentBranchRate = $currentCoverage.BranchRate
        Verdict = $coverageVerdict
    }

    Write-Host ""
    $covColor = if ($lineDiff -lt -3) { "Yellow" } elseif ($lineDiff -gt 3) { "Green" } else { "Gray" }
    Write-Host "  Coverage: $($baselineCoverage.LineRate)% -> $($currentCoverage.LineRate)% ($([math]::Round($lineDiff,1))%)" -ForegroundColor $covColor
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
    TestType = "UnitTest"
    Summary = @{
        TotalTests = $comparisons.Count
        Regressions = $regressionCount
        Warnings = $warningCount
        Improvements = $improvementCount
        Normal = $normalCount
    }
    Coverage = $coverageComparison
    Thresholds = @{
        DurationWarningPercent = 20
        CoverageDropWarningPercent = 3
    }
    Comparisons = $comparisons
}

$output | ConvertTo-Json -Depth 10 | Set-Content $CompareOutput -Encoding UTF8

Write-Host "  비교 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $CompareOutput" -ForegroundColor White
Write-Host ""

if ($regressionCount -gt 0) {
    Write-Host "  ** 테스트 회귀가 감지되었습니다! **" -ForegroundColor Red
    exit 1
}
