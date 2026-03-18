<#
.SYNOPSIS
    baseline 벤치마크를 실행하고 결과를 results/baseline/ 에 저장합니다.
.DESCRIPTION
    BenchmarkDotNet을 Release 모드로 실행하여 기준선 성능 데이터를 수집합니다.
    기존 baseline 결과가 있으면 백업 후 덮어씁니다.
#>
param(
    [string]$Filter = "*"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BenchmarkProject = Join-Path $ProjectRoot "benchmarks/SampleApi.Benchmarks"
$BaselineDir = Join-Path $ProjectRoot "results/baseline"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Baseline 벤치마크 실행" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 기존 결과 백업
if (Test-Path $BaselineDir) {
    $backupDir = "${BaselineDir}_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    Write-Host "[INFO] 기존 baseline 결과를 백업합니다: $backupDir" -ForegroundColor Yellow
    Copy-Item -Path $BaselineDir -Destination $backupDir -Recurse
    Remove-Item -Path "$BaselineDir/*" -Recurse -Force
}
else {
    New-Item -ItemType Directory -Path $BaselineDir -Force | Out-Null
}

Write-Host "[1/3] 프로젝트 빌드 중 (Release)..." -ForegroundColor Green
dotnet build $BenchmarkProject -c Release --nologo -v quiet
if ($LASTEXITCODE -ne 0) { throw "빌드 실패" }

Write-Host "[2/3] 벤치마크 실행 중 (이 작업은 몇 분 소요됩니다)..." -ForegroundColor Green
Push-Location $BenchmarkProject
try {
    dotnet run -c Release --no-build -- --filter "$Filter" --exporters json csv
}
finally {
    Pop-Location
}

if ($LASTEXITCODE -ne 0) { throw "벤치마크 실행 실패" }

# 결과 복사
Write-Host "[3/3] 결과를 baseline 폴더로 복사 중..." -ForegroundColor Green
$artifactsDir = Join-Path $BenchmarkProject "BenchmarkDotNet.Artifacts/results"

if (Test-Path $artifactsDir) {
    Copy-Item -Path "$artifactsDir/*" -Destination $BaselineDir -Recurse -Force
    Write-Host ""
    Write-Host "  Baseline 결과가 저장되었습니다:" -ForegroundColor Green
    Write-Host "  $BaselineDir" -ForegroundColor White
    Write-Host ""
    Get-ChildItem $BaselineDir -Filter "*.json" | ForEach-Object {
        Write-Host "    - $($_.Name)" -ForegroundColor Gray
    }
}
else {
    Write-Host "[WARN] BenchmarkDotNet 결과 폴더를 찾을 수 없습니다." -ForegroundColor Yellow
    Write-Host "       $artifactsDir" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "  완료!" -ForegroundColor Cyan
