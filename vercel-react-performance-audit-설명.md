# Vercel React 성능 검토 보고서 — 구성·기준·운영 설명

`vercel-react-performance-audit.html`을 **구성**, **기준**, **운영** 세 가지 축으로 정리한 설명입니다.

---

## 1. 구성 (Structure)

보고서는 **한 페이지 웹 문서**로, 아래 순서로 고정된 목차를 가집니다.

| 순서 | 섹션 | 설명 |
|------|------|------|
| 1 | **요약** | CRITICAL/HIGH·MEDIUM 이슈 수, 권장 개선 수, 적합 항목 수를 카드로 표시. 검토 범위(barrel 임포트, useQuery/useMutation, lazy, memo, passive 리스너 등)를 한 줄로 요약. |
| 2 | **성능 지표 (Core Web Vitals)** | LCP, INP, CLS, FCP, TBT, Bundle size의 의미·권장값 표. 본 검토에서 다루는 규칙이 **어떤 지표에 영향을 주는지** 매핑. 측정 방법(Lighthouse, web-vitals 등) 안내. |
| 3 | **1~8 카테고리별 검토** | Vercel React Best Practices 8개 카테고리별로 규칙명·상태(적합/권장/미사용 등)·설명을 테이블/문단으로 기술. |
| 4 | **우선순위별 액션 아이템** | CRITICAL → HIGH → MEDIUM → LOW 순으로 “무엇을 할지” 체크리스트 형태로 정리. |
| 5 | **참고** | 기준 출처(Vercel React Best Practices), 스킬/rule 파일 참조, **문서 표시 규칙**(라이트 모드 기본) 안내. |
| 6 | **변경 이력** | improvement-log 연동 안내 및 과거 변경 요약. |

**특징**

- **목차(TOC)** 로 각 섹션으로 점프 가능.
- **섹션 단위**로 나뉘어 있어, “요약만”, “기준만”, “액션만” 보기 쉬움.
- **요약 → 지표 → 카테고리 → 액션 → 참고 → 이력** 순서가 매 실행마다 동일해, 전/후 비교와 회귀 확인이 용이함.

---

## 2. 기준 (Criteria)

보고서가 “통과/개선 필요”를 판단하는 **기준**은 다음 두 층으로 이뤄집니다.

### 2.1 Core Web Vitals + 부가 지표

- **LCP** (Largest Contentful Paint): 메인 콘텐츠 노출 시점 — 권장 ≤2.5s  
- **INP** (Interaction to Next Paint): 상호작용 후 반응 — 권장 ≤200ms  
- **CLS** (Cumulative Layout Shift): 레이아웃 안정성 — 권장 ≤0.1  
- **FCP** (First Contentful Paint): 첫 콘텐츠 — 권장 ≤1.8s  
- **TBT** (Total Blocking Time): 메인 스레드 블로킹 — 권장 ≤200ms  
- **Bundle size**: JS/CSS 번들 — 최소화  

이 지표들은 “어디를 개선하면 LCP/INP 등에 도움이 되는지” 설명할 때 사용됩니다.

### 2.2 Vercel React Best Practices (57 rules, 8 categories)

| 카테고리 | 우선순위 | 내용 예 |
|----------|----------|---------|
| 1. Eliminating Waterfalls | CRITICAL | `async-parallel`, `async-suspense-boundaries` 등 비동기·Suspense 사용 |
| 2. Bundle Size Optimization | CRITICAL | `bundle-barrel-imports`, `bundle-dynamic-imports` (lazy) |
| 3. Server-Side Performance | HIGH | RSC, API 라우트 등 (SPA는 N/A 가능) |
| 4. Client-Side Data Fetching | MEDIUM–HIGH | SWR/React Query 디듀플·캐싱, passive 리스너, localStorage 스키마 |
| 5. Re-render Optimization | MEDIUM | memo, lazy state init, `startTransition`/`useTransition` |
| 6. Rendering Performance | MEDIUM | 조건부 렌더(0 렌더 방지), `content-visibility` |
| 7. JavaScript Performance | LOW–MEDIUM | Map/Set, 루프 최적화 등 |
| 8. Advanced Patterns | LOW | ref·useLatest·초기화 1회 패턴 등 |

**규칙 → 지표 매핑 예 (보고서 내 “본 검토 이슈 → 영향 지표”)**

- `bundle-barrel-imports` → LCP, FCP, TTI, Bundle size  
- `client-localstorage-schema` → TBT, INP  
- `rendering-conditional-render` → 버그 방지(0 렌더 등)  
- `rerender-transitions` → INP, TBT  
- `client-passive-event-listeners` → INP, TBT  
- `rendering-content-visibility` → LCP, TBT  

즉, **“어떤 규칙을 지키면 어떤 지표가 좋아지는지”**가 보고서에 명시되어, 판정과 액션이 한 줄로 이어지도록 되어 있습니다.

---

## 3. 운영 (Operations)

보고서를 **어떻게 생성·갱신·활용하는지**에 대한 운영 방식입니다.

### 3.1 생성·갱신

- **Skill**으로 “동일 목차”가 정해져 있으므로, 실행할 때마다 **같은 구조**의 HTML이 생성됩니다.  
- 개선 사항은 `docs/performance-audit/improvement-log.md` 등에 기록한 뒤,  
  `npm run update-performance-report`(또는 해당 스킬/스크립트) 실행 시 **변경 이력** 섹션 등에 반영되도록 할 수 있습니다.  
- **문서 표시 규칙**: 라이트 모드 기본. 스킬/규칙에 따라 생성·갱신 시 라이트 테마 색상을 사용합니다.

### 3.2 활용

- **리뷰**: 요약 카드로 상태를 빠르게 파악하고, 카테고리별 테이블에서 “어디가 적합/개선 대상인지” 확인.  
- **액션**: “우선순위별 액션 아이템”을 PR·스프린트 단위로 할당하고, 완료 시 improvement-log에 기록.  
- **전/후 비교**: 이전에 생성한 보고서와 **목차·섹션 구조가 같기 때문에** diff·회귀 확인이 쉽습니다.  
- **시연/공유**: 한 장 HTML로 공유 가능하며, 목차 링크로 원하는 섹션만 바로 열 수 있습니다.

### 3.3 정리

| 항목 | 내용 |
|------|------|
| **구성** | 요약 → 성능 지표 → 1~8 카테고리 → 액션 → 참고 → 변경 이력으로 고정. |
| **기준** | Core Web Vitals + Bundle 등 지표 + Vercel 57 rules(8 categories). 규칙–지표 매핑으로 “왜 이걸 하면 좋은지” 설명. |
| **운영** | Skill/스크립트로 동일 목차 보고서 생성, improvement-log로 이력 유지, PR/스프린트에서 액션 실행·전/후 비교. |

이렇게 **구성·기준·운영**이 한 문서에 담겨 있어, “한 장 보고서”로 검토 결과를 재현 가능하고 비교 가능하게 유지할 수 있습니다.
