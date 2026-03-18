<#
.SYNOPSIS
    current(변경 후) 벤치마크를 실행하고 결과를 results/current/ 에 저장합니다.
#>
param(
    [string]$Filter = "*"
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BenchmarkProject = Join-Path $ProjectRoot "benchmarks/SampleApi.Benchmarks"
$CurrentDir = Join-Path $ProjectRoot "results/current"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Current 벤치마크 실행" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 기존 결과 정리
if (Test-Path $CurrentDir) {
    Remove-Item -Path "$CurrentDir/*" -Recurse -Force
}
else {
    New-Item -ItemType Directory -Path $CurrentDir -Force | Out-Null
}

# BenchmarkDotNet artifacts 정리 (이전 실행 결과와 혼동 방지)
$artifactsDir = Join-Path $BenchmarkProject "BenchmarkDotNet.Artifacts/results"
if (Test-Path $artifactsDir) {
    Remove-Item -Path "$artifactsDir/*" -Recurse -Force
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
Write-Host "[3/3] 결과를 current 폴더로 복사 중..." -ForegroundColor Green

if (Test-Path $artifactsDir) {
    Copy-Item -Path "$artifactsDir/*" -Destination $CurrentDir -Recurse -Force
    Write-Host ""
    Write-Host "  Current 결과가 저장되었습니다:" -ForegroundColor Green
    Write-Host "  $CurrentDir" -ForegroundColor White
    Write-Host ""
    Get-ChildItem $CurrentDir -Filter "*.json" | ForEach-Object {
        Write-Host "    - $($_.Name)" -ForegroundColor Gray
    }
}
else {
    Write-Host "[WARN] BenchmarkDotNet 결과 폴더를 찾을 수 없습니다." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "  완료! 이제 compare-benchmarks.ps1 을 실행하세요." -ForegroundColor Cyan
