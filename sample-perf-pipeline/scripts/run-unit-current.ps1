<#
.SYNOPSIS
    Unit Test 현재(변경 후)를 실행하고 결과를 results/unit-current/ 에 저장합니다.
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$TestProject = Join-Path $ProjectRoot "tests/SampleApi.Tests"
$CurrentDir = Join-Path $ProjectRoot "results/unit-current"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Unit Test Current 실행" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# 기존 결과 정리
if (Test-Path $CurrentDir) {
    Remove-Item -Path "$CurrentDir/*" -Recurse -Force
}
else {
    New-Item -ItemType Directory -Path $CurrentDir -Force | Out-Null
}

Write-Host "[1/2] Unit Test 실행 중 (TRX + Coverage)..." -ForegroundColor Green

$trxFile = Join-Path $CurrentDir "results.trx"
$coverageDir = Join-Path $CurrentDir "coverage"

dotnet test $TestProject `
    --configuration Release `
    --logger "trx;LogFileName=$trxFile" `
    --collect:"XPlat Code Coverage" `
    --results-directory $coverageDir `
    --nologo `
    --verbosity quiet

if ($LASTEXITCODE -ne 0) {
    Write-Host "[WARN] 일부 테스트가 실패했습니다. 결과는 저장됩니다." -ForegroundColor Yellow
}

# TRX/Coverage 결과 정리
Write-Host "[2/2] 결과 정리 중..." -ForegroundColor Green

$targetTrx = Join-Path $CurrentDir "results.trx"

if (-not (Test-Path $targetTrx)) {
    $trxFiles = Get-ChildItem $coverageDir -Filter "*.trx" -Recurse -ErrorAction SilentlyContinue
    if (-not $trxFiles) {
        $trxFiles = Get-ChildItem $CurrentDir -Filter "*.trx" -Recurse -ErrorAction SilentlyContinue
    }
    if ($trxFiles) {
        $src = $trxFiles[0].FullName
        if ($src -ne $targetTrx) {
            Copy-Item $src $targetTrx -Force
        }
    }
}
if (Test-Path $targetTrx) { Write-Host "  TRX: results.trx" -ForegroundColor Gray }

$targetCov = Join-Path $CurrentDir "coverage.cobertura.xml"
$coverageFiles = Get-ChildItem $coverageDir -Filter "coverage.cobertura.xml" -Recurse -ErrorAction SilentlyContinue
if ($coverageFiles) {
    $src = $coverageFiles[0].FullName
    if ($src -ne $targetCov) {
        Copy-Item $src $targetCov -Force
    }
    Write-Host "  Coverage: coverage.cobertura.xml" -ForegroundColor Gray
}

Write-Host ""
Write-Host "  Unit Test Current 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $CurrentDir" -ForegroundColor White
Write-Host ""
Get-ChildItem $CurrentDir -File | ForEach-Object {
    Write-Host "    - $($_.Name)" -ForegroundColor Gray
}
Write-Host ""
Write-Host "  완료! 이제 compare-unit-tests.ps1 을 실행하세요." -ForegroundColor Cyan
