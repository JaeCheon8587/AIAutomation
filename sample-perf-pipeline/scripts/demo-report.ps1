<#
.SYNOPSIS
    샘플 비교 데이터로 HTML 리포트를 데모합니다.
    실제 벤치마크 실행 없이 리포트 파이프라인을 검증할 수 있습니다.
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$CompareOutput = Join-Path $ProjectRoot "results/comparison.json"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  데모 비교 데이터 생성" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$demoData = @{
    Timestamp = (Get-Date -Format "o")
    Summary = @{
        TotalBenchmarks = 12
        Regressions = 3
        Warnings = 2
        Improvements = 4
        Normal = 3
    }
    Thresholds = @{
        NormalPercent = 3
        WarningPercent = 10
        RegressionPercent = 20
    }
    Comparisons = @(
        # Monitoring - 회귀
        @{
            Method = "GetStatus_Slow"
            Parameters = "DeviceCount=1000"
            BaselineMeanNs = 15200.5
            CurrentMeanNs = 45800.3
            MeanChangePercent = 201.3
            BaselineAllocatedBytes = 256
            CurrentAllocatedBytes = 2048
            MemoryChangePercent = 700.0
            Verdict = "Regression"
        },
        @{
            Method = "AggregateStatus_Slow"
            Parameters = "DeviceCount=1000"
            BaselineMeanNs = 28500.0
            CurrentMeanNs = 42000.0
            MeanChangePercent = 47.4
            BaselineAllocatedBytes = 4096
            CurrentAllocatedBytes = 8192
            MemoryChangePercent = 100.0
            Verdict = "Regression"
        },
        # DataParsing - 회귀
        @{
            Method = "ToCsv_Slow"
            Parameters = "RecordCount=500"
            BaselineMeanNs = 520000.0
            CurrentMeanNs = 780000.0
            MeanChangePercent = 50.0
            BaselineAllocatedBytes = 131072
            CurrentAllocatedBytes = 262144
            MemoryChangePercent = 100.0
            Verdict = "Regression"
        },
        # 경고
        @{
            Method = "Parse_Slow"
            Parameters = "RecordCount=500"
            BaselineMeanNs = 180000.0
            CurrentMeanNs = 207000.0
            MeanChangePercent = 15.0
            BaselineAllocatedBytes = 65536
            CurrentAllocatedBytes = 72000
            MemoryChangePercent = 9.9
            Verdict = "Warning"
        },
        @{
            Method = "BatchSerializeSlow"
            Parameters = "BatchSize=1000"
            BaselineMeanNs = 950000.0
            CurrentMeanNs = 1100000.0
            MeanChangePercent = 15.8
            BaselineAllocatedBytes = 524288
            CurrentAllocatedBytes = 600000
            MemoryChangePercent = 14.4
            Verdict = "Warning"
        },
        # 개선
        @{
            Method = "GetStatus_Fast"
            Parameters = "DeviceCount=1000"
            BaselineMeanNs = 42.5
            CurrentMeanNs = 35.2
            MeanChangePercent = -17.2
            BaselineAllocatedBytes = 0
            CurrentAllocatedBytes = 0
            MemoryChangePercent = 0
            Verdict = "Improvement"
        },
        @{
            Method = "AggregateStatus_Fast"
            Parameters = "DeviceCount=1000"
            BaselineMeanNs = 8500.0
            CurrentMeanNs = 6200.0
            MeanChangePercent = -27.1
            BaselineAllocatedBytes = 512
            CurrentAllocatedBytes = 384
            MemoryChangePercent = -25.0
            Verdict = "Improvement"
        },
        @{
            Method = "Parse_Fast"
            Parameters = "RecordCount=500"
            BaselineMeanNs = 95000.0
            CurrentMeanNs = 78000.0
            MeanChangePercent = -17.9
            BaselineAllocatedBytes = 32768
            CurrentAllocatedBytes = 28000
            MemoryChangePercent = -14.6
            Verdict = "Improvement"
        },
        @{
            Method = "ToCsv_Fast"
            Parameters = "RecordCount=500"
            BaselineMeanNs = 45000.0
            CurrentMeanNs = 38000.0
            MeanChangePercent = -15.6
            BaselineAllocatedBytes = 16384
            CurrentAllocatedBytes = 14000
            MemoryChangePercent = -14.6
            Verdict = "Improvement"
        },
        # 정상
        @{
            Method = "Serialize_Fast"
            Parameters = "BatchSize=1000"
            BaselineMeanNs = 850.0
            CurrentMeanNs = 862.0
            MeanChangePercent = 1.4
            BaselineAllocatedBytes = 512
            CurrentAllocatedBytes = 512
            MemoryChangePercent = 0
            Verdict = "Normal"
        },
        @{
            Method = "Serialize_Slow"
            Parameters = "BatchSize=1000"
            BaselineMeanNs = 1200.0
            CurrentMeanNs = 1225.0
            MeanChangePercent = 2.1
            BaselineAllocatedBytes = 1024
            CurrentAllocatedBytes = 1024
            MemoryChangePercent = 0
            Verdict = "Normal"
        },
        @{
            Method = "Filter_Fast"
            Parameters = "BatchSize=1000"
            BaselineMeanNs = 5200.0
            CurrentMeanNs = 5150.0
            MeanChangePercent = -1.0
            BaselineAllocatedBytes = 4096
            CurrentAllocatedBytes = 4096
            MemoryChangePercent = 0
            Verdict = "Normal"
        }
    )
}

$demoData | ConvertTo-Json -Depth 10 | Set-Content $CompareOutput -Encoding UTF8

Write-Host "  데모 comparison.json 생성 완료" -ForegroundColor Green
Write-Host "  $CompareOutput" -ForegroundColor White
Write-Host ""
Write-Host "  이제 generate-report.ps1 을 실행하세요." -ForegroundColor Cyan
