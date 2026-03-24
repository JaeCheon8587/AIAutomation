<#
.SYNOPSIS
    전체 3단계 테스트 파이프라인을 실행합니다.
    Unit Test → API Test → Benchmark → 통합 리포트
.DESCRIPTION
    게이트 패턴: 이전 단계 Regression 시 다음 단계 스킵 옵션 지원
    AI 분석: ANTHROPIC_API_KEY가 설정된 경우에만 실행
#>
param(
    [switch]$SkipOnRegression,    # 이전 단계 Regression 시 다음 단계 스킵
    [switch]$SkipUnitTests,
    [switch]$SkipApiTests,
    [switch]$SkipBenchmarks,
    [switch]$SkipAI,
    [switch]$NoOpen,
    [int]$ApiPort = 5000
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ScriptsDir = $PSScriptRoot

Write-Host ""
Write-Host "  ================================================================" -ForegroundColor Magenta
Write-Host "   3-Stage Test Pipeline" -ForegroundColor Magenta
Write-Host "   Unit Test -> API Test -> Benchmark -> Unified Report" -ForegroundColor Magenta
Write-Host "  ================================================================" -ForegroundColor Magenta
Write-Host ""

$stageResults = @{
    UnitTest = "Skipped"
    ApiTest = "Skipped"
    Benchmark = "Skipped"
}

$hasRegression = $false

# ═══════════════════════════════════════════════
# Stage 1: Unit Test
# ═══════════════════════════════════════════════
if (-not $SkipUnitTests) {
    Write-Host ""
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "   Stage 1: Unit Test" -ForegroundColor Cyan
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""

    try {
        # Baseline
        & "$ScriptsDir/run-unit-baseline.ps1"

        # Current
        & "$ScriptsDir/run-unit-current.ps1"

        # Compare
        $compareExit = 0
        try {
            & "$ScriptsDir/compare-unit-tests.ps1"
        }
        catch {
            $compareExit = 1
        }

        if ($compareExit -ne 0 -or (Test-Path (Join-Path $ProjectRoot "results/unit-comparison.json"))) {
            $unitJson = Get-Content (Join-Path $ProjectRoot "results/unit-comparison.json") -Raw | ConvertFrom-Json
            if ($unitJson.Summary.Regressions -gt 0) {
                $stageResults.UnitTest = "Failed"
                $hasRegression = $true
            }
            else {
                $stageResults.UnitTest = "Passed"
            }
        }

        # AI 분석
        if (-not $SkipAI -and $env:ANTHROPIC_API_KEY) {
            & "$ScriptsDir/analyze-unit-tests-with-ai.ps1"
        }

        Write-Host ""
        Write-Host "  Stage 1 결과: $($stageResults.UnitTest)" -ForegroundColor $(if ($stageResults.UnitTest -eq "Passed") { "Green" } else { "Red" })
    }
    catch {
        Write-Host "  [ERROR] Stage 1 실패: $_" -ForegroundColor Red
        $stageResults.UnitTest = "Error"
    }
}
else {
    Write-Host "  [SKIP] Stage 1: Unit Test (--SkipUnitTests)" -ForegroundColor Yellow
}

# 게이트 체크
if ($SkipOnRegression -and $hasRegression) {
    Write-Host ""
    Write-Host "  [GATE] Unit Test에서 Regression 감지 - 이후 단계를 건너뜁니다." -ForegroundColor Red
    Write-Host ""
}
else {

# ═══════════════════════════════════════════════
# Stage 2: API Test
# ═══════════════════════════════════════════════
if (-not $SkipApiTests) {
    Write-Host ""
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "   Stage 2: API Test" -ForegroundColor Cyan
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""

    try {
        # Baseline
        & "$ScriptsDir/run-api-baseline.ps1" -Port $ApiPort

        # Current
        & "$ScriptsDir/run-api-current.ps1" -Port $ApiPort

        # Compare
        try {
            & "$ScriptsDir/compare-api-tests.ps1"
        }
        catch {}

        if (Test-Path (Join-Path $ProjectRoot "results/api-comparison.json")) {
            $apiJson = Get-Content (Join-Path $ProjectRoot "results/api-comparison.json") -Raw | ConvertFrom-Json
            if ($apiJson.Summary.Regressions -gt 0) {
                $stageResults.ApiTest = "Failed"
                $hasRegression = $true
            }
            else {
                $stageResults.ApiTest = "Passed"
            }
        }

        # AI 분석
        if (-not $SkipAI -and $env:ANTHROPIC_API_KEY) {
            & "$ScriptsDir/analyze-api-tests-with-ai.ps1"
        }

        Write-Host ""
        Write-Host "  Stage 2 결과: $($stageResults.ApiTest)" -ForegroundColor $(if ($stageResults.ApiTest -eq "Passed") { "Green" } else { "Red" })
    }
    catch {
        Write-Host "  [ERROR] Stage 2 실패: $_" -ForegroundColor Red
        $stageResults.ApiTest = "Error"
    }
}
else {
    Write-Host "  [SKIP] Stage 2: API Test (--SkipApiTests)" -ForegroundColor Yellow
}

# 게이트 체크
if ($SkipOnRegression -and $hasRegression -and $stageResults.ApiTest -ne "Skipped") {
    Write-Host ""
    Write-Host "  [GATE] API Test에서 Regression 감지 - Benchmark를 건너뜁니다." -ForegroundColor Red
    Write-Host ""
}
else {

# ═══════════════════════════════════════════════
# Stage 3: Benchmark
# ═══════════════════════════════════════════════
if (-not $SkipBenchmarks) {
    Write-Host ""
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "   Stage 3: Benchmark" -ForegroundColor Cyan
    Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""

    try {
        # Baseline
        & "$ScriptsDir/run-baseline.ps1"

        # Current
        & "$ScriptsDir/run-current.ps1"

        # Compare
        try {
            & "$ScriptsDir/compare-benchmarks.ps1"
        }
        catch {}

        if (Test-Path (Join-Path $ProjectRoot "results/comparison.json")) {
            $benchJson = Get-Content (Join-Path $ProjectRoot "results/comparison.json") -Raw | ConvertFrom-Json
            if ($benchJson.Summary.Regressions -gt 0) {
                $stageResults.Benchmark = "Failed"
            }
            else {
                $stageResults.Benchmark = "Passed"
            }
        }

        # AI 분석
        if (-not $SkipAI -and $env:ANTHROPIC_API_KEY) {
            & "$ScriptsDir/analyze-with-ai.ps1"
        }

        Write-Host ""
        Write-Host "  Stage 3 결과: $($stageResults.Benchmark)" -ForegroundColor $(if ($stageResults.Benchmark -eq "Passed") { "Green" } else { "Red" })
    }
    catch {
        Write-Host "  [ERROR] Stage 3 실패: $_" -ForegroundColor Red
        $stageResults.Benchmark = "Error"
    }
}
else {
    Write-Host "  [SKIP] Stage 3: Benchmark (--SkipBenchmarks)" -ForegroundColor Yellow
}

} # end gate check 2
} # end gate check 1

# ═══════════════════════════════════════════════
# Stage 4: Unified Report
# ═══════════════════════════════════════════════
Write-Host ""
Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "   Generating Unified Report" -ForegroundColor Cyan
Write-Host "  ════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

$reportParams = @{}
if ($NoOpen) { $reportParams["NoOpen"] = $true }

& "$ScriptsDir/generate-unified-report.ps1" @reportParams

# ═══════════════════════════════════════════════
# Final Summary
# ═══════════════════════════════════════════════
Write-Host ""
Write-Host "  ================================================================" -ForegroundColor Magenta
Write-Host "   Pipeline Complete" -ForegroundColor Magenta
Write-Host "  ================================================================" -ForegroundColor Magenta
Write-Host ""

$stageColor = @{
    "Passed" = "Green"
    "Failed" = "Red"
    "Error" = "Red"
    "Skipped" = "Yellow"
}

Write-Host "  Stage 1 (Unit Test) : $($stageResults.UnitTest)" -ForegroundColor $stageColor[$stageResults.UnitTest]
Write-Host "  Stage 2 (API Test)  : $($stageResults.ApiTest)" -ForegroundColor $stageColor[$stageResults.ApiTest]
Write-Host "  Stage 3 (Benchmark) : $($stageResults.Benchmark)" -ForegroundColor $stageColor[$stageResults.Benchmark]
Write-Host ""

$anyFail = $stageResults.Values | Where-Object { $_ -in @("Failed", "Error") }
if ($anyFail) {
    Write-Host "  ** 일부 단계에서 문제가 감지되었습니다. 통합 리포트를 확인하세요. **" -ForegroundColor Red
    exit 1
}
else {
    Write-Host "  모든 단계가 정상 완료되었습니다!" -ForegroundColor Green
    exit 0
}
