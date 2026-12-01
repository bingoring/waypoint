# CI 표준의 출처

`blocks.md`와 템플릿이 기대는 외부 사실이다. 조사 노트 전체는 waypoint 플러그인 레포의 `docs/superpowers/specs/2026-12-01-ci-standard-research.md`에 있다.

- 확인 수준: `재확인`(원문을 다시 내려받아 문장이나 값을 직접 확인), `원문 확인`(조사 때 원문을 읽음), `공식 확인`(공식 문서나 API 응답), `로컬 실행 확인`(직접 실행해 봄), `추론`(문구에서 추론), `확인 못 함`.
- 조회일은 모두 2026-12-01이다. 다른 날 다시 조회하면 그 행의 조회일을 고친다.

## 회사와 기준 문서

| id | 사실 | 출처 | 조회일 | 확인 수준 |
|---|---|---|---|---|
| `G-SWE23` | PR(presubmit)에는 빠르고 믿을 만한 검사만 두고, 큰 테스트와 불안정한 테스트는 머지 뒤(postsubmit)로 보낸다. TAP 제출 평균 대기 약 11분 | https://abseil.io/resources/swe-book/html/ch23.html | 2026-12-01 | 원문 확인 |
| `G-SWE20` | 정적 분석은 리뷰 시점에 두고, 새 검사는 유효 오탐 10% 미만이어야 들인다(Tricorder) | https://abseil.io/resources/swe-book/html/ch20.html | 2026-12-01 | 원문 확인 |
| `G-SWE11` | 플래키율 약 0.15%, 1%에 가까우면 테스트가 가치를 잃는다. 자동 재실행은 원인 회피다 | https://abseil.io/resources/swe-book/html/ch11.html | 2026-12-01 | 원문 확인 |
| `G-COV` | 전체 커버리지를 강제하지 않는다. 자발적 단계 3: 프로젝트 60%·변경분 70%, 4: 75%·80%, 5: 90%·90% | https://homes.cs.washington.edu/~rjust/publ/google_coverage_fse_2019.pdf (표 2) | 2026-12-01 | 재확인 |
| `META-INFER` | 같은 분석기를 diff 시점으로 옮기자 수정률 0%에서 70% 이상으로 | https://discovery.ucl.ac.uk/10084236/1/O%27Hearn%20AAM%20scaling-static-analysis-at-facebook.pdf | 2026-12-01 | 원문 확인 |
| `SHOPIFY-CI` | 코어 모놀리스 CI 목표 p95 10분(45분에서 18분까지 줄임). CI 시간의 68%가 테스트 전 준비 | https://shopify.engineering/faster-shopify-ci | 2026-12-01 | 재확인 |
| `SHOPIFY-FLAKY` | 기본 브랜치의 전체 스위트에서 실패한 테스트를 자동 비활성화하고 소유자에게 알린다 | https://shopify.engineering/spark-joy-by-running-fewer-tests | 2026-12-01 | 원문 확인 |
| `WOOWA-TEST` | 하위 브랜치 병합 때 단위 테스트, 상위 브랜치 병합 때 통합 테스트까지 | https://techblog.woowahan.com/14874/ | 2026-12-01 | 원문 확인 |
| `WOOWA-VR` | 디자인 시스템 시각 회귀를 MR 파이프라인에서만 돌림 | https://techblog.woowahan.com/17081/ | 2026-12-01 | 원문 확인 |
| `SCORECARD` | Token-Permissions(최상단 읽기 전용), Dangerous-Workflow(`pull_request_target`), Pinned-Dependencies(해시 고정), SAST | https://github.com/ossf/scorecard/blob/main/docs/checks.md | 2026-12-01 | 원문 확인 |
| `STARTER` | GitHub starter의 osv-scanner 워크플로는 PR과 주기 실행을 함께 둔다 | https://github.com/actions/starter-workflows/tree/main/code-scanning | 2026-12-01 | 원문 확인 |
| (기준 없음) | SAST, 의존성 취약점, 비밀 정보 스캔, 라이선스, 크기 예산, 성능·접근성 검사의 PR 기준(숫자)은 조사한 회사 어디에서도 공개 원문을 찾지 못했다. `blocks.md`의 `공개 근거 없음`이 이것이다 | 조사 부록 A 머리 | 2026-12-01 | 확인 못 함 |

## 대표 오픈소스

| id | 사실 | 출처 | 조회일 | 확인 수준 |
|---|---|---|---|---|
| `OSS-FLUTTER` | 포맷·분석·단위 테스트를 PR에서 한다. 커버리지 강제는 Very Good Ventures 템플릿만(기본값 100). immich는 OpenAPI·SQL 스키마 최신 검사, AppFlowy는 Rust `fmt --check`·`clippy -D warnings` | https://github.com/VeryGoodOpenSource/very_good_workflows/blob/main/.github/workflows/flutter_package.yml , https://github.com/immich-app/immich/blob/main/.github/workflows/test.yml , https://github.com/AppFlowy-IO/AppFlowy/blob/main/.github/workflows/rust_ci.yaml | 2026-12-01 | 재확인(VGV 기본값), 원문 확인 |
| `OSS-RN` | 타입 검사·린트·jest는 모두 PR. 모바일 E2E는 야간(bluesky)이나 라벨(mattermost)로 미룬다. expo는 매일 전체 스위트 | https://github.com/bluesky-social/social-app/blob/main/.github/workflows/nightly-e2e.yml , https://github.com/mattermost/mattermost-mobile/blob/main/.github/workflows/ci.yml , https://github.com/expo/expo/blob/main/.github/workflows/sdk.yml | 2026-12-01 | 원문 확인 |
| `OSS-WEB` | 린트·타입·단위 테스트는 PR. 번들 예산은 excalidraw 340 kB 고정, grafana 증가 50KiB. Lighthouse·시각 회귀를 쓰는 앱 레포는 0곳. cal.com은 `npm audit` critical만 실패 | https://github.com/excalidraw/excalidraw/blob/master/.github/workflows/size-limit.yml , https://github.com/grafana/grafana/blob/main/.github/workflows/pr-bundle-size.yml , https://github.com/calcom/cal.com/blob/main/.github/workflows/pr.yml | 2026-12-01 | 재확인(두 크기 값), 원문 확인 |
| `OSS-GO` | golangci-lint와 테스트는 PR. `-race`(cli, gitea), govulncheck(cli, grafana), DB 서비스 컨테이너 통합 테스트(gitea), proto 깨는 변경 검사(grafana) | https://github.com/cli/cli/blob/trunk/.github/workflows/lint.yml , https://github.com/go-gitea/gitea/blob/main/.github/workflows/pull-db-tests.yml , https://github.com/grafana/grafana/blob/main/.github/workflows/govulncheck.yml | 2026-12-01 | 원문 확인 |
| `OSS-MAC` | PR에서는 서명 없는 빌드와 테스트, 또는 SwiftLint만 한다. 서명·공증은 네 곳 모두 기본 브랜치나 출시 단계 | https://github.com/coteditor/CotEditor/blob/main/.github/workflows/test.yml , https://github.com/sparkle-project/Sparkle/blob/2.x/.github/workflows/ci.yml , https://github.com/lwouis/alt-tab-macos/blob/master/.github/workflows/ci_cd.yml , https://github.com/jordanbaird/Ice/blob/main/.github/workflows/lint.yml | 2026-12-01 | 원문 확인 |
| `OSS-AGG` | 경로 필터와 필수 검사를 함께 쓰는 레포는 「변경 감지 잡 → 잡별 `if`」 위에 `if: always()` 집계 잡을 두고, 집계 잡은 `run` 안에서 결과를 단언한다 | https://github.com/calcom/cal.com/blob/main/.github/workflows/pr.yml , https://github.com/bluesky-social/social-app/blob/main/.github/workflows/lint.yml , https://github.com/supabase/supabase/blob/master/.github/workflows/studio-unit-tests.yml , https://github.com/immich-app/immich/blob/main/.github/workflows/test.yml | 2026-12-01 | 원문 확인 |

## GitHub 제약

| id | 사실 | 출처 | 조회일 | 확인 수준 |
|---|---|---|---|---|
| `GH-PATHS` | 워크플로가 `paths` 필터로 돌지 않으면 그 검사는 Pending으로 남는다. 잡이 `if`로 건너뛰면 Success로 보고된다 | https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax , https://docs.github.com/en/pull-requests/reference/status-checks | 2026-12-01 | 재확인 |
| `GH-PROTECT` | 브랜치 보호·룰셋·필수 검사는 공개 레포와 Pro 이상의 비공개 레포에서만 된다 | https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches | 2026-12-01 | 재확인(app-factory에서 403 실측) |
| `GH-MQ` | 머지 큐는 조직 소유 레포에서만 된다. 표준은 머지 큐를 쓰지 않는다 | https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/merging-a-pull-request-with-a-merge-queue | 2026-12-01 | 추론(문구가 조직 소유만 열거) |
| `GH-BILLING` | 공개 레포의 표준 러너는 무료. 무료 플랜 비공개 레포는 월 $12 포함(Linux 2코어 $0.006/분이면 약 2,000분). macOS $0.062/분 | https://docs.github.com/en/billing/concepts/product-billing/github-actions , https://docs.github.com/en/billing/reference/actions-runner-pricing | 2026-12-01 | 재확인 |
| `GH-SECURITY` | CodeQL, 비밀 스캐닝, dependency-review는 공개 레포에서만 무료로 된다. 무료 플랜 개인 비공개 레포는 안 된다 | https://docs.github.com/en/code-security/code-scanning/introduction-to-code-scanning/about-code-scanning , https://docs.github.com/en/code-security/secret-scanning/introduction/about-secret-scanning | 2026-12-01 | 공식 확인 |
| `GH-DEPENDABOT` | Dependabot 알림과 보안 업데이트는 공개·비공개 레포 모두 된다 | https://docs.github.com/en/code-security/dependabot/dependabot-alerts/about-dependabot-alerts | 2026-12-01 | 공식 확인 |
| `GH-CHECKS-CLI` | `gh pr checks`: 검사가 없으면 `no checks reported`와 종료 코드 1, 대기 중이면 8 | https://cli.github.com/manual/gh_pr_checks | 2026-12-01 | 로컬 실행 확인 |

## 템플릿이 쓰는 도구 버전

다시 조회할 때는 `gh api repos/<레포>/releases/latest --jq .tag_name`으로 최신 태그를 보고, 액션은 `gh api repos/<레포>/git/ref/tags/<태그> --jq .object.sha`로 커밋 SHA를 확인한다. 바꾸면 `plugin/templates/ci/`의 모든 파일과 이 표를 함께 고친다(`grep -rn '<옛 버전>' plugin/templates/ci`).

| id | 도구 | 버전 | 쓰는 곳 | 출처 | 조회일 | 확인 수준 |
|---|---|---|---|---|---|---|
| `TOOL-CHECKOUT` | actions/checkout | v7.0.1, 커밋 `3d3c42e5aac5ba805825da76410c181273ba90b1` | 템플릿 세 워크플로 | https://github.com/actions/checkout/releases/tag/v7.0.1 | 2026-12-01 | 공식 확인(태그의 커밋 SHA 조회) |
| `TOOL-OSV` | osv-scanner(이미지 `ghcr.io/google/osv-scanner`) | v2.7.1 | `pr.yml` `deps-vuln`, `periodic.yml` `vuln-scan` | https://github.com/google/osv-scanner/releases/tag/v2.7.1 | 2026-12-01 | 공식 확인 |
| `TOOL-GITLEAKS` | gitleaks(이미지 `zricethezav/gitleaks`) | v8.30.1 | `pr.yml` `secrets` | https://github.com/gitleaks/gitleaks/releases/tag/v8.30.1 | 2026-12-01 | 공식 확인 |

## 템플릿을 만들며 확인한 것

| id | 사실 | 방법 | 조회일 | 확인 수준 |
|---|---|---|---|---|
| `VERIFY-OSV` | osv-scanner `scan source -r --format json`의 종료 코드는 취약점 없음 0, 있음 1, 패키지 없음 128(출력 없음)이다. 취약점 id는 `.results[].packages[].vulnerabilities[].id`에 있다 | 로컬 osv-scanner 2.7.0으로 새로 만든 가짜 `package-lock.json`(lodash 4.17.15, is-number 7.0.0)과 빈 폴더를 스캔 | 2026-12-01 | 로컬 실행 확인(2.7.0. 템플릿 이미지는 2.7.1) |
| `VERIFY-CHECKRUNS` | `commits/<sha>/check-runs` 응답의 각 항목에 `name`, `status`, `conclusion`, `completed_at`이 있고, 없으면 `check_runs`가 빈 배열이다 | `gh api`로 공개 레포 tokens-are-running-out의 커밋을 조회 | 2026-12-01 | 공식 확인(API 응답) |
| `VERIFY-GHRUN` | 「시간 예산」과 「기본 브랜치 검사 상태」의 `gh run list` 명령이 동작한다. 워크플로가 없는 레포에서는 404로 끝난다 | 공개 레포 tokens-are-running-out(`ci.yml`)과 shadow(워크플로 없음)에 실행 | 2026-12-01 | 로컬 실행 확인 |

## 미확인 사항

설계 9절에서 넘어온 것이다. 확인하면 이 절에서 위 표로 옮긴다.

- **osv-scanner 자체의 PR 비교 모드.** 확인하지 않고, 설계 9절의 대안(기준 브랜치와 PR 결과를 각각 스캔해 비교)을 `pr.yml` `deps-vuln`에 두었다. 비교에 쓰는 출력 형식은 `VERIFY-OSV`로 확인했다.
- **CodeQL 검사가 어떤 조건에서 실패로 끝나는지**(새 경고의 심각도 기본값). 성숙 단계 공개 레포에서 CodeQL을 관문으로 둘 때, 관문으로 둘 심각도를 그 CI 스테이지에서 정한다.
- **무료 플랜 비공개 레포에서 GitHub Environment의 보호 규칙(필수 승인자)을 쓸 수 있는지.** 수동 실행 운영 배포의 둘째 관문으로 쓰려면 필요하다.
- **변경분 커버리지 도구가 Flutter(lcov), Jest, Go, Swift에서 모두 되는지.** 품질 수준이 변경분 커버리지를 요구하는 레포의 CI 스테이지에서 확인한다.
- **gitleaks 이미지가 Actions 러너에서 체크아웃 폴더를 그대로 읽는지.** app-factory `ci.yml`이 같은 명령을 쓰고 있지만, 이 템플릿으로 만든 워크플로를 실제로 돌려 보지는 않았다.
