<#
.SYNOPSIS
    Unit Test 베이스라인을 실행하고 결과를 results/unit-baseline/ 에 저장합니다.
.DESCRIPTION
    dotnet test를 TRX + Code Coverage로 실행하여 기준선 데이터를 수집합니다.
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$TestProject = Join-Path $ProjectRoot "tests/SampleApi.Tests"
$BaselineDir = Join-Path $ProjectRoot "results/unit-baseline"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  Unit Test Baseline 실행" -ForegroundColor Cyan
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

Write-Host "[1/2] Unit Test 실행 중 (TRX + Coverage)..." -ForegroundColor Green

$trxFile = Join-Path $BaselineDir "results.trx"
$coverageDir = Join-Path $BaselineDir "coverage"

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

$targetTrx = Join-Path $BaselineDir "results.trx"

# TRX: --logger가 직접 BaselineDir에 생성했으면 이미 있음, 아니면 coverage 하위에서 찾아 복사
if (-not (Test-Path $targetTrx)) {
    $trxFiles = Get-ChildItem $coverageDir -Filter "*.trx" -Recurse -ErrorAction SilentlyContinue
    if (-not $trxFiles) {
        $trxFiles = Get-ChildItem $BaselineDir -Filter "*.trx" -Recurse -ErrorAction SilentlyContinue
    }
    if ($trxFiles) {
        $src = $trxFiles[0].FullName
        if ($src -ne $targetTrx) {
            Copy-Item $src $targetTrx -Force
        }
    }
}
if (Test-Path $targetTrx) { Write-Host "  TRX: results.trx" -ForegroundColor Gray }

# Cobertura coverage.xml 찾기
$targetCov = Join-Path $BaselineDir "coverage.cobertura.xml"
$coverageFiles = Get-ChildItem $coverageDir -Filter "coverage.cobertura.xml" -Recurse -ErrorAction SilentlyContinue
if ($coverageFiles) {
    $src = $coverageFiles[0].FullName
    if ($src -ne $targetCov) {
        Copy-Item $src $targetCov -Force
    }
    Write-Host "  Coverage: coverage.cobertura.xml" -ForegroundColor Gray
}

Write-Host ""
Write-Host "  Unit Test Baseline 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $BaselineDir" -ForegroundColor White
Write-Host ""
Get-ChildItem $BaselineDir -File | ForEach-Object {
    Write-Host "    - $($_.Name)" -ForegroundColor Gray
}
Write-Host ""
Write-Host "  완료!" -ForegroundColor Cyan
