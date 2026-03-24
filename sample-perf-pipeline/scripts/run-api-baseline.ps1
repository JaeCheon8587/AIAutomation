<#
.SYNOPSIS
    API Test 베이스라인을 실행합니다.
    API 서버 시작 → Newman 실행 → 결과를 results/api-baseline/에 저장 → 서버 종료
#>
param(
    [int]$Port = 5000,
    [int]$WaitSeconds = 5
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$ApiProject = Join-Path $ProjectRoot "src/SampleApi"
$CollectionFile = Join-Path $ProjectRoot "newman/sample-api-collection.json"
$EnvFile = Join-Path $ProjectRoot "newman/local-env.json"
$BaselineDir = Join-Path $ProjectRoot "results/api-baseline"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  API Test Baseline 실행" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Newman 설치 확인
$newmanPath = Get-Command newman -ErrorAction SilentlyContinue
if (-not $newmanPath) {
    Write-Host "[INFO] Newman이 설치되어 있지 않습니다. 설치 중..." -ForegroundColor Yellow
    npm install -g newman
}

# 기존 결과 백업
if (Test-Path $BaselineDir) {
    $backupDir = "${BaselineDir}_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    Write-Host "[INFO] 기존 baseline 결과를 백업합니다" -ForegroundColor Yellow
    Copy-Item -Path $BaselineDir -Destination $backupDir -Recurse
    Remove-Item -Path "$BaselineDir/*" -Recurse -Force
}
else {
    New-Item -ItemType Directory -Path $BaselineDir -Force | Out-Null
}

# API 서버 시작
Write-Host "[1/3] API 서버 시작 중 (port $Port)..." -ForegroundColor Green

$env:ASPNETCORE_URLS = "http://localhost:$Port"
$serverProcess = Start-Process -FilePath "dotnet" `
    -ArgumentList "run --project `"$ApiProject`" --configuration Release --no-launch-profile" `
    -PassThru -WindowStyle Hidden

Write-Host "  서버 PID: $($serverProcess.Id)" -ForegroundColor Gray
Write-Host "  $WaitSeconds 초 대기 중..." -ForegroundColor Gray
Start-Sleep -Seconds $WaitSeconds

# 서버 헬스 체크
try {
    $healthCheck = Invoke-RestMethod -Uri "http://localhost:$Port/health" -TimeoutSec 10
    Write-Host "  서버 상태: $($healthCheck.status)" -ForegroundColor Green
}
catch {
    Write-Host "[ERROR] 서버가 응답하지 않습니다. 서버를 종료합니다." -ForegroundColor Red
    Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
    throw "API 서버 시작 실패"
}

# Newman 실행
Write-Host "[2/3] Newman 실행 중..." -ForegroundColor Green

$newmanOutput = Join-Path $BaselineDir "newman-results.json"

try {
    newman run $CollectionFile `
        --environment $EnvFile `
        --reporters cli --reporters json `
        --reporter-json-export $newmanOutput `
        --timeout-request 10000

    if ($LASTEXITCODE -ne 0) {
        Write-Host "[WARN] 일부 API 테스트가 실패했습니다." -ForegroundColor Yellow
    }
}
finally {
    # 서버 종료
    Write-Host "[3/3] API 서버 종료 중..." -ForegroundColor Green
    Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
    Write-Host "  서버가 종료되었습니다." -ForegroundColor Gray
}

Write-Host ""
Write-Host "  API Test Baseline 결과가 저장되었습니다:" -ForegroundColor Green
Write-Host "  $BaselineDir" -ForegroundColor White
Write-Host ""
Get-ChildItem $BaselineDir -File | ForEach-Object {
    Write-Host "    - $($_.Name)" -ForegroundColor Gray
}
Write-Host ""
Write-Host "  완료!" -ForegroundColor Cyan
