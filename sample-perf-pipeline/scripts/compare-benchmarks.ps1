<#
.SYNOPSIS
    baseline과 current 벤치마크 결과를 비교합니다.
.DESCRIPTION
    BenchmarkDotNet JSON 결과를 파싱하여 Mean, Allocated 지표를 비교하고
    임계값에 따라 정상/경고/심각을 판정합니다.

    임계값:
    - ±3%  : 정상 (노이즈 범위)
    - +10% : 경고
    - +20% : 심각 (회귀)
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BaselineDir = Join-Path $ProjectRoot "results/baseline"
$CurrentDir = Join-Path $ProjectRoot "results/current"
$CompareOutput = Join-Path $ProjectRoot "results/comparison.json"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  벤치마크 비교 분석" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# JSON 파일 검증
$baselineFiles = Get-ChildItem $BaselineDir -Filter "*-report-full.json" -ErrorAction SilentlyContinue
$currentFiles = Get-ChildItem $CurrentDir -Filter "*-report-full.json" -ErrorAction SilentlyContinue

if (-not $baselineFiles) { throw "baseline 결과가 없습니다. run-baseline.ps1 을 먼저 실행하세요." }
if (-not $currentFiles) { throw "current 결과가 없습니다. run-current.ps1 을 먼저 실행하세요." }

function Parse-BenchmarkJson($filePath) {
    $json = Get-Content $filePath -Raw | ConvertFrom-Json
    $results = @{}

    foreach ($benchmark in $json.Benchmarks) {
        $fullName = $benchmark.FullName
        $meanNs = $benchmark.Statistics.Mean
        # Memory 정보: Allocated bytes
        $allocatedBytes = 0
        if ($benchmark.Memory -and $benchmark.Memory.BytesAllocatedPerOperation) {
            $allocatedBytes = $benchmark.Memory.BytesAllocatedPerOperation
        }

        $params = ""
        if ($benchmark.Parameters) {
            $params = $benchmark.Parameters
        }

        $key = "$fullName|$params"
        $results[$key] = @{
            FullName = $fullName
            Method = $benchmark.Method
            Parameters = $params
            MeanNs = $meanNs
            AllocatedBytes = $allocatedBytes
        }
    }
    return $results
}

# 모든 결과 파일 파싱
$baselineResults = @{}
$currentResults = @{}

foreach ($file in $baselineFiles) {
    $parsed = Parse-BenchmarkJson $file.FullName
    foreach ($key in $parsed.Keys) { $baselineResults[$key] = $parsed[$key] }
}

foreach ($file in $currentFiles) {
    $parsed = Parse-BenchmarkJson $file.FullName
    foreach ($key in $parsed.Keys) { $currentResults[$key] = $parsed[$key] }
}

# 비교 수행
$comparisons = @()
$regressionCount = 0
$warningCount = 0
$improvementCount = 0
$normalCount = 0

foreach ($key in $baselineResults.Keys) {
    if (-not $currentResults.ContainsKey($key)) {
        Write-Host "[SKIP] baseline에만 존재: $key" -ForegroundColor Yellow
        continue
    }

    $base = $baselineResults[$key]
    $curr = $currentResults[$key]

    # Mean 시간 변화율 계산
    $meanChange = 0
    if ($base.MeanNs -gt 0) {
        $meanChange = (($curr.MeanNs - $base.MeanNs) / $base.MeanNs) * 100
    }

    # 메모리 변화율 계산
    $memChange = 0
    if ($base.AllocatedBytes -gt 0) {
        $memChange = (($curr.AllocatedBytes - $base.AllocatedBytes) / $base.AllocatedBytes) * 100
    }

    # 판정
    $verdict = "Normal"
    if ($meanChange -gt 20 -or $memChange -gt 20) {
        $verdict = "Regression"
        $regressionCount++
    }
    elseif ($meanChange -gt 10 -or $memChange -gt 10) {
        $verdict = "Warning"
        $warningCount++
    }
    elseif ($meanChange -lt -3) {
        $verdict = "Improvement"
        $improvementCount++
    }
    else {
        $normalCount++
    }

    $comparison = @{
        Method = $base.Method
        Parameters = $base.Parameters
        BaselineMeanNs = [math]::Round($base.MeanNs, 2)
        CurrentMeanNs = [math]::Round($curr.MeanNs, 2)
        MeanChangePercent = [math]::Round($meanChange, 2)
        BaselineAllocatedBytes = $base.AllocatedBytes
        CurrentAllocatedBytes = $curr.AllocatedBytes
        MemoryChangePercent = [math]::Round($memChange, 2)
        Verdict = $verdict
    }

    $comparisons += $comparison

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

    $meanFormatted = if ($meanChange -ge 0) { "+$([math]::Round($meanChange,1))%" } else { "$([math]::Round($meanChange,1))%" }
    $memFormatted = if ($memChange -ge 0) { "+$([math]::Round($memChange,1))%" } else { "$([math]::Round($memChange,1))%" }

    Write-Host "$symbol $($base.Method) ($($base.Parameters))  Time: $meanFormatted  Mem: $memFormatted" -ForegroundColor $color
}

# 요약
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  요약" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  회귀 (Regression) : $regressionCount" -ForegroundColor Red
Write-Host "  경고 (Warning)    : $warningCount" -ForegroundColor Yellow
Write-Host "  개선 (Improvement): $improvementCount" -ForegroundColor Green
Write-Host "  정상 (Normal)     : $normalCount" -ForegroundColor Gray
Write-Host ""

# 결과를 JSON으로 저장
$output = @{
    Timestamp = (Get-Date -Format "o")
    Summary = @{
        TotalBenchmarks = $comparisons.Count
        Regressions = $regressionCount
        Warnings = $warningCount
        Improvements = $improvementCount
        Normal = $normalCount
    }
    Thresholds = @{
        NormalPercent = 3
        WarningPercent = 10
        RegressionPercent = 20
    }
    Comparisons = $comparisons
}

$output | ConvertTo-Json -Depth 10 | Set-Content $CompareOutput -Encoding UTF8

Write-Host "  비교 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $CompareOutput" -ForegroundColor White
Write-Host ""

if ($regressionCount -gt 0) {
    Write-Host "  ** 성능 회귀가 감지되었습니다! **" -ForegroundColor Red
    Write-Host "  generate-report.ps1 을 실행하여 상세 리포트를 확인하세요." -ForegroundColor Red
    exit 1
}
