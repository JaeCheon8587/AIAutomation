# AI Automation

AX(AI Transformation) 전환을 위한 AI 자동화 기술 리서치 및 성능 파이프라인 샘플 프로젝트.

## 프로젝트 구조

```
AIAutomation/
├── ai-automation-research.md          # AI 자동화 리서치 보고서 (단일)
├── ai-automation-research-merged.md   # AI 자동화 리서치 보고서 (통합본)
├── vercel-react-performance-audit-설명.md  # Vercel 스타일 성능 리포트 설명
├── xlab-dev-automation-research.html  # XLab 개발 자동화 리서치
├── after_report.html                  # 성능 분석 리포트 예시
│
└── sample-perf-pipeline/              # .NET 성능 벤치마크 파이프라인
    ├── SamplePerfPipeline.sln
    ├── src/SampleApi/                 # 샘플 API (모니터링, 퍼블리시, 데이터파싱)
    ├── tests/SampleApi.Tests/         # xUnit 단위 테스트
    ├── benchmarks/SampleApi.Benchmarks/  # BenchmarkDotNet 벤치마크
    ├── scripts/                       # PowerShell 자동화 스크립트
    │   ├── run-baseline.ps1           # 베이스라인 벤치마크 실행
    │   ├── run-current.ps1            # 현재 코드 벤치마크 실행
    │   ├── compare-benchmarks.ps1     # baseline vs current 수치 비교
    │   ├── analyze-with-ai.ps1        # Claude AI 성능 분석
    │   ├── generate-report.ps1        # Vercel 스타일 HTML 리포트 생성
    │   └── demo-report.ps1            # 데모용 리포트 생성
    ├── templates/                     # 리포트 HTML 템플릿
    └── results/                       # 벤치마크 결과 (baseline, current, comparison)
```

## 성능 파이프라인 사용법

### 사전 요구사항

- .NET 6 SDK
- PowerShell 7 (`pwsh`)
- `ANTHROPIC_API_KEY` 환경변수 (AI 분석 시)

### 실행 순서

```powershell
# 1. 베이스라인 벤치마크 측정
pwsh scripts/run-baseline.ps1

# 2. 코드 변경 후 현재 벤치마크 측정
pwsh scripts/run-current.ps1

# 3. baseline vs current 수치 비교
pwsh scripts/compare-benchmarks.ps1

# 4. Claude AI로 성능 회귀 원인 분석
pwsh scripts/analyze-with-ai.ps1

# 5. HTML 리포트 생성
pwsh scripts/generate-report.ps1
```

> **참고**: `powershell.exe`(5.1)에서 파싱 에러가 발생할 수 있으므로 반드시 `pwsh.exe`(PowerShell 7)를 사용하세요.

## 리서치 범위

- 기간: 2025-01 ~ 2026-03
- 대상: WPF + ASP.NET 기반 모니터링 시스템
- 주요 주제:
  - AI 모니터링 & 이상탐지
  - AI 코드 생성 & 개발 보조
  - AI 테스트 자동화
  - AI 성능 분석 & 지표 산출
  - AIOps & 인프라 자동화
  - AI DevOps & CI/CD
  - LLM Agent & 워크플로우 자동화
  - Microsoft AI 생태계
