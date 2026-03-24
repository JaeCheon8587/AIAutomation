# Claude Octopus Plugin - Skill Map

## Multi-AI 사용 스킬 (Codex + Gemini + Claude)

| 커맨드 | 간략한 설명 | 상세설명 |
|---|---|---|
| `/octo:discover` | Multi-AI 리서치 | Codex(기술 조사) + Gemini(대안 조사) + Claude(종합). 주제를 넓게 탐색하여 옵션과 패턴을 수집. Double Diamond 1단계 |
| `/octo:define` | Multi-AI 요구사항 정의 | Codex(기술 요구사항/엣지케이스) + Gemini(비즈니스/사용자 니즈) + Claude(합의 도출). 스코프 확정, 제약조건 식별, 우선순위 분류(P0/P1/P2). Double Diamond 2단계 |
| `/octo:develop` | Multi-AI 구현 + 품질 게이트 | 3개 AI가 구현 방향을 검증하며 코드 작성. 품질 게이트를 통과해야 다음 단계 진행. Double Diamond 3단계 |
| `/octo:deliver` | Multi-AI 검증/리뷰 | 3개 AI가 독립적으로 코드 리뷰 + 보안 감사 + 최종 검증 수행. Double Diamond 4단계 |
| `/octo:embrace` | Double Diamond 전체 실행 | Discover→Define→Develop→Deliver 4단계를 처음부터 끝까지 자동 순차 실행. 각 단계마다 3개 AI 병렬 분석 |
| `/octo:multi` | 강제 3개 AI 병렬 실행 | 같은 태스크를 Codex+Gemini+Claude에게 동시에 질문. 관점 비교, 크로스체크, 검증 목적. 비용 확인 후 실행 |
| `/octo:debate` | 4자 AI 구조화 토론 | Claude(진행자) + Codex + Gemini + Sonnet이 라운드 기반 토론. Adversarial/Collaborative 모드. 의사결정에 다양한 관점 제공 |
| `/octo:validate` | 3관점 품질 점수 | Codex+Gemini+Claude가 코드 품질/보안/완성도를 4차원 점수로 평가. 75/100 통과 기준 |
| `/octo:review` | 멀티 AI 코드 리뷰 | 3개 AI가 각각 보안/성능/유지보수성 관점으로 코드 리뷰. PR 인라인 코멘트 지원 |
| `/octo:research` | 딥 리서치 | `/octo:discover`와 동일한 flow-discover 스킬 실행. 독립 리서치 목적 (워크플로우 연계 없이 단독 사용 가능) |
| `/octo:staged-review` | 2단계 스펙+품질 리뷰 | Stage 1: 스펙 준수 검증(맞는 것을 만들었나?) → Stage 2: 코드 품질(잘 만들었나?). Stage 1 통과 필수 |

## Claude 단독 사용 스킬

| 커맨드 | 간략한 설명 | 상세설명 |
|---|---|---|
| `/octo:prd` | AI 최적화 PRD 작성 | 타겟 사용자/문제/성공기준 질문 후 PRD 문서 생성. 100점 스코어링 프레임워크 적용. 웹 리서치 포함 |
| `/octo:prd-score` | PRD 채점 | 기존 PRD를 100점 AI 최적화 프레임워크로 평가. 부족한 영역 식별 및 개선 제안 |
| `/octo:quick` | 빠른 실행 모드 | 버그 픽스, 설정 변경, 소규모 리팩토링 등 Double Diamond 없이 빠르게 처리. 오버헤드 최소화 |
| `/octo:debug` | 체계적 디버깅 | 근본 원인 조사 없이 수정 금지 (Iron Law). Phase 1(조사) 완료 후에만 수정 허용. 에러/실패/예상 밖 동작 대응 |
| `/octo:tdd` | 테스트 주도 개발 | Red-Green-Refactor 강제. "테스트 없이 프로덕션 코드 금지" Iron Law. 테스트 먼저 → 코드 → 리팩토링 |
| `/octo:plan` | 전략적 실행 계획 수립 | 5가지 질문으로 의도 캡처 → 라우팅 분석 → 가중치별 4단계 플랜 생성. 실행은 `/octo:embrace`로 별도 |
| `/octo:brainstorm` | 창의적 브레인스토밍 | Pattern Spotting, Paradox Hunting, Naming the Unnamed, Contrast Creation 4가지 발견 기법으로 아이디어 탐색 |
| `/octo:deck` | 슬라이드 덱 생성 | 브리프 수집 → 리서치(선택) → 아웃라인 승인 → PPTX 내보내기. document-skills 플러그인 필요 |
| `/octo:docs` | 문서 포맷 변환 | Markdown → DOCX/PPTX/XLSX 변환. 리서치/분석 결과를 전문 문서 포맷으로 출력 |
| `/octo:extract` | 디자인/아키텍처 역공학 | 코드베이스에서 토큰, 컴포넌트, 서비스, API 추출. C4 다이어그램 자동 생성. PRD 역생성 가능 |
| `/octo:loop` | 반복 실행 루프 | 목표 → 최대 반복 설정 → 실행 → 평가 → 루프/완료. 점진적 개선이 필요한 작업에 사용 |
| `/octo:parallel` | 대규모 태스크 분할 | 복합 태스크를 독립 작업 패키지로 분할, 각각 별도 claude -p 프로세스에서 병렬 실행. Team of Teams |
| `/octo:meta-prompt` | 프롬프트 최적화 생성 | 요구사항 수집 → 태스크 분해 → 전문가 배정 → 검증 가능한 최적 프롬프트 생성 |
| `/octo:pipeline` | URL 콘텐츠 분석 | URL 수집 → 콘텐츠 가져오기 → 구조/심리/설득 패턴 병렬 해체 → 재현 가능한 가이드 생성 |
| `/octo:spec` | NLSpec 구조화 명세 | Multi-AI 리서치 기반 구조화된 스펙 문서 작성. 8단계 강제 실행. 자연어로 정밀한 스펙 작성 |
| `/octo:factory` | 자율 파이프라인 | Spec-in → Software-out. 스펙 입력하면 코드가 나오는 Dark Factory 자율 모드 |

## 시스템/관리 스킬

| 커맨드 | 간략한 설명 | 상세설명 |
|---|---|---|
| `/octo` | 스마트 라우터 | 자연어 입력을 분석해 적절한 스킬로 자동 라우팅. 단일 진입점 |
| `/octo:setup` | 초기 설정 | 프로바이더 자동 감지, API 키 설정, 인증 확인, 비용 최적화 설정 |
| `/octo:doctor` | 환경 진단 | 11개 카테고리 점검 (프로바이더, 인증, 훅, 스케줄러 등). 문제 사전 감지 |
| `/octo:model-config` | AI 모델 설정 | Codex/Gemini/Claude 모델 버전 및 설정 관리 |
| `/octo:km` | Knowledge 모드 전환 | Dev↔Knowledge 모드 수동 오버라이드. 자동 감지가 틀릴 때만 사용 |
| `/octo:dev` | 개발 모드 전환 | 소프트웨어 개발에 최적화된 모드로 전환 |
| `/octo:sentinel` | GitHub 작업 모니터 | 이슈, PR, CI 실패를 감지하고 트리아지 |
| `/octo:schedule` | 예약 작업 관리 | 워크플로우 잡 추가/목록/삭제/활성화/비활성화/로그 확인 |
| `/octo:scheduler` | 스케줄러 데몬 관리 | 예약 워크플로우 러너 데몬 시작/중지/상태 확인 |
| `/octo:claw` | OpenClaw 인스턴스 관리 | macOS/Ubuntu/Docker/OCI/Proxmox 크로스 플랫폼 서비스 라이프사이클 관리 |
| `/octo:design-ui-ux` | UI/UX 시스템 설계 | 스타일 가이드, 팔레트, 타이포, 컴포넌트 스펙 설계 |

---

## Skill Map - Mermaid Diagrams

### 전체 구조

```mermaid
graph TB
    subgraph ENTRY["진입점"]
        ROUTER["/octo<br/>스마트 라우터"]
    end

    subgraph MULTI_AI["Multi-AI 스킬 (Codex + Gemini + Claude)"]
        subgraph DD["Double Diamond 워크플로우"]
            DISCOVER["/octo:discover<br/>Multi-AI 리서치"]
            DEFINE["/octo:define<br/>요구사항 정의"]
            DEVELOP["/octo:develop<br/>구현 + 품질 게이트"]
            DELIVER["/octo:deliver<br/>검증/리뷰"]
            EMBRACE["/octo:embrace<br/>4단계 전체 실행"]
        end

        subgraph VERIFY["검증/의사결정"]
            MULTI["/octo:multi<br/>강제 3AI 병렬"]
            DEBATE["/octo:debate<br/>4자 AI 토론"]
            VALIDATE["/octo:validate<br/>3관점 품질 점수"]
            REVIEW["/octo:review<br/>멀티 AI 코드 리뷰"]
            STAGED["/octo:staged-review<br/>2단계 리뷰"]
        end

        RESEARCH["/octo:research<br/>딥 리서치"]
    end

    subgraph CLAUDE_ONLY["Claude 단독 스킬"]
        subgraph PLANNING["기획/문서"]
            PLAN["/octo:plan<br/>전략 계획 수립"]
            PRD["/octo:prd<br/>PRD 작성"]
            PRDSCORE["/octo:prd-score<br/>PRD 채점"]
            SPEC["/octo:spec<br/>NLSpec 명세"]
        end

        subgraph DEV_TOOLS["개발 도구"]
            QUICK["/octo:quick<br/>빠른 실행"]
            DEBUG["/octo:debug<br/>체계적 디버깅"]
            TDD["/octo:tdd<br/>TDD"]
            LOOP["/octo:loop<br/>반복 루프"]
            PARALLEL["/octo:parallel<br/>태스크 분할"]
            FACTORY["/octo:factory<br/>자율 파이프라인"]
        end

        subgraph CREATIVE["생산성/창의"]
            BRAINSTORM["/octo:brainstorm<br/>브레인스토밍"]
            META["/octo:meta-prompt<br/>프롬프트 최적화"]
            PIPELINE["/octo:pipeline<br/>콘텐츠 분석"]
            EXTRACT["/octo:extract<br/>역공학"]
        end

        subgraph DOCS["문서 출력"]
            DECK["/octo:deck<br/>슬라이드 생성"]
            DOCS_CMD["/octo:docs<br/>DOCX/PPTX/XLSX"]
        end
    end

    subgraph SYSTEM["시스템 관리"]
        SETUP["/octo:setup<br/>초기 설정"]
        DOCTOR["/octo:doctor<br/>환경 진단"]
        MODEL["/octo:model-config<br/>모델 설정"]
        KM["/octo:km<br/>Knowledge 모드"]
        DEVMODE["/octo:dev<br/>개발 모드"]
        SENTINEL["/octo:sentinel<br/>GitHub 모니터"]
        SCHEDULE["/octo:schedule<br/>예약 작업"]
        SCHEDULER["/octo:scheduler<br/>스케줄러 데몬"]
        CLAW["/octo:claw<br/>OpenClaw 관리"]
        DESIGN["/octo:design-ui-ux<br/>UI/UX 설계"]
    end

    ROUTER --> MULTI_AI
    ROUTER --> CLAUDE_ONLY
    ROUTER --> SYSTEM

    DISCOVER --> DEFINE --> DEVELOP --> DELIVER
    EMBRACE -.->|전체 자동| DISCOVER

    RESEARCH -.->|동일 스킬| DISCOVER

    style ENTRY fill:#3291ff,color:#fff
    style DD fill:#1a1a2e,color:#ededed
    style VERIFY fill:#1a1a2e,color:#ededed
    style PLANNING fill:#1a1a2e,color:#ededed
    style DEV_TOOLS fill:#1a1a2e,color:#ededed
    style CREATIVE fill:#1a1a2e,color:#ededed
    style DOCS fill:#1a1a2e,color:#ededed
    style SYSTEM fill:#1a1a2e,color:#ededed
    style MULTI_AI fill:#0d1117,color:#ededed
    style CLAUDE_ONLY fill:#0d1117,color:#ededed
```

### Double Diamond 워크플로우 상세

```mermaid
graph LR
    subgraph DIAMOND1["첫 번째 다이아몬드 (문제 공간)"]
        D1_START((" "))
        DISC["/octo:discover<br/>넓게 탐색<br/>─────────<br/>Codex: 기술 조사<br/>Gemini: 대안 조사<br/>Claude: 종합"]
        DEF["/octo:define<br/>좁게 수렴<br/>─────────<br/>Codex: 기술 요구사항<br/>Gemini: 비즈니스 니즈<br/>Claude: 합의 도출"]
        D1_START --> DISC --> DEF
    end

    subgraph DIAMOND2["두 번째 다이아몬드 (솔루션 공간)"]
        DEV_D["/octo:develop<br/>넓게 시도<br/>─────────<br/>코드 작성<br/>테스트 작성<br/>품질 게이트"]
        DEL["/octo:deliver<br/>좁게 수렴<br/>─────────<br/>Codex: 코드 리뷰<br/>Gemini: 보안 감사<br/>Claude: 최종 검증"]
        DEV_D --> DEL
    end

    DEF --> DEV_D
    DEL --> DONE((완료))

    style DIAMOND1 fill:#162447,color:#ededed
    style DIAMOND2 fill:#1f4068,color:#ededed
    style DONE fill:#50e3c2,color:#000
```

### 추천 워크플로우 조합

```mermaid
graph TD
    subgraph IDEATION["아이디어 → PRD 파이프라인"]
        GM["grill-me<br/>머릿속을 꺼냄<br/>논리 모순 제거"]
        DEF2["/octo:define<br/>3개 AI가<br/>요구사항 보완"]
        PRD2["/octo:prd<br/>PRD 문서 작성"]
        SCORE["/octo:prd-score<br/>75점 이상?"]

        GM --> DEF2 --> PRD2 --> SCORE
        SCORE -->|요구사항 부족| DEF2
        SCORE -->|논리 모순| GM
        SCORE -->|문서만 약함| PRD2
        SCORE -->|통과| DONE2((PRD 완성))
    end

    subgraph FULLDEV["전체 개발 파이프라인"]
        PLAN2["/octo:plan<br/>전략 계획"]
        EMB["/octo:embrace<br/>4단계 자동 실행"]
        REV["/octo:review<br/>멀티 AI 리뷰"]

        PLAN2 --> EMB --> REV
        REV -->|문제 발견| EMB
        REV -->|통과| DONE3((배포 준비))
    end

    subgraph QUICKFIX["빠른 수정"]
        DBG["/octo:debug<br/>근본 원인 조사"]
        QK["/octo:quick<br/>빠른 수정"]
        TDD2["/octo:tdd<br/>테스트 추가"]

        DBG --> QK --> TDD2
    end

    style IDEATION fill:#0d1117,color:#ededed
    style FULLDEV fill:#0d1117,color:#ededed
    style QUICKFIX fill:#0d1117,color:#ededed
    style DONE2 fill:#50e3c2,color:#000
    style DONE3 fill:#50e3c2,color:#000
```
