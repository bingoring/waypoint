# 프로젝트 성격별 CI 표준 — 조사 부록

- 조회일: 2026-12-01
- 본문: [프로젝트 성격별 CI 표준 설계](2026-12-01-ci-standard-design.md)
- 이 부록은 설계 중에 서브에이전트 세 개가 쓴 조사 노트를 그대로 모은 것이다. 확인 수준은 노트마다 표기법이 다르므로 각 절 머리의 설명을 따른다.
- 설계 본문의 기준값으로 쓴 사실은 설계자가 원문을 다시 내려받아 확인했다(본문 3절의 「재확인」 표시).

---

# 부록 A. 회사별 PR CI

## 회사별 PR CI 조사 노트 (조회일 2026-12-01 전부)

표기: 「원문 확인」= 이번 조사에서 원문 페이지·PDF를 직접 읽어 확인. 「2차 출처」= 검색 결과 요약·스니펫만 봄(원문 열람 실패 포함). 「확인 못 함」= 자료를 못 찾음.
주의: 일부 원문은 WebFetch가 요약 모델을 거치므로 숫자는 가능하면 PDF를 pdftotext로 직접 확인한 것만 「원문 확인(PDF 직접)」으로 구분했다. 글의 작성 시점이 오래된 것도 많다(연도 병기).

### 모든 회사 공통으로 못 찾은 항목
SAST, 의존성 취약점, 비밀 정보 스캔, 라이선스 검사, 앱 크기·번들 예산, 성능·접근성 검사 — 조사한 회사 모두 PR CI 기준(숫자 포함)을 다룬 공개 원문을 못 찾음 = 「확인 못 함」. (예외: Google Tricorder의 정적 분석, Meta Infer/Zoncolan의 정적 분석만 확인.)

---

### 1. Google
**PR(presubmit)에서 하는 것**
- presubmit 원칙: "only fast, reliable ones". 보통 해당 프로젝트 자기 테스트만, 주로 작은 테스트(단위). 느리거나 불안정한 테스트는 presubmit에서 뺌. (원문 확인)
- TAP presubmit은 빠른 부분집합이며, 통과하면 나머지 테스트도 통과할 확률이 95% 이상. 변경 제출 평균 대기 약 11분. TAP은 하루 5만 건 넘는 변경, 40억 개 넘는 테스트 케이스. (원문 확인)
- 정적 분석 Tricorder: 코드 리뷰에서 비차단 경고로 표시(리뷰어가 "Please fix" 요청 가능). 컴파일러 수준의 완전 기계적 검사만 빌드를 깨뜨림. presubmit은 팀이 원하면 "특정 분류의 Tricorder 이슈 0건"을 필수로 걸 수 있음. 새 검사는 "유효 오탐 10% 미만"이어야 도입, 전체 유효 오탐률은 5% 미만. (원문 확인)
- 변경분 커버리지: 코드 리뷰(Critique)에 줄 단위·집계로 표시. TAP이 테스트 통과를 판정한 뒤에만 계산(변경목록 커버리지는 TAP 결과를 최대 10분 기다림). (원문 확인, PDF 직접)

**머지 뒤·야간로 미루는 것**
- 큰 테스트(비밀폐·불안정·자원 소모 큼)는 TAP 밖 별도 postsubmit 연속 빌드. postsubmit은 "더 긴 시간과 약간의 불안정 허용", presubmit을 빠져나간 문제는 postsubmit에서 잡고 일부 롤백 감수. (원문 확인)
- Takeout 사례: 설정 검사를 presubmit으로 당기자 "서버 불량 95%" 예방, 야간 배포 실패 50% 감소. E2E는 2시간마다 postsubmit. (원문 확인)

**커버리지 숫자 기준 (「Code Coverage at Google」, FSE 2019)**
- Google은 전체 코드베이스에 커버리지 임계값을 강제하지 않음. 커버리지 계산 자체도 필수 아님(프로젝트·팀이 선택). (원문 확인, PDF 직접)
- 자발적 5단계 알림 체계: L3 = 프로젝트 60% / 변경목록 70%, L4 = 75% / 80%, L5 = 90% / 90%. 즉 "프로젝트 전체"와 "변경목록(변경분)" 두 기준을 모두 둠. (원문 확인, PDF 직접)
- 일일 10억 줄, 7개 언어 계산. 개발자 설문 512명 응답(17%) 중 60% 긍정, 24% 중립, 16% 부정. (원문 확인)
- 블로그 「Code Coverage Best Practices」(2020)의 "60 허용/75 칭찬/90 모범"과 "신규 코드만 게이트" 언급: 검색 요약으로만 확인, 블로그 본문 열람 실패 = 2차 출처. 같은 60/75/90 숫자는 위 논문 Table 2로 원문 확인됨.

**플래키 테스트**
- 책: 플래키율 약 0.15%(하루 수천 건), "1%에 가까워지면 테스트가 가치를 잃기 시작", 자동 재실행은 근본 원인 회피일 뿐. 일부 팀은 플래키 테스트를 presubmit에서 임시 제거, 여러 번 시도 허용. (원문 확인, SWE book ch11·ch23)
- 2016 블로그의 "테스트의 약 16%가 어느 정도 플래키, 실행의 1.5%" 수치는 검색 요약·논문 인용으로만 확인 = 2차 출처. 블로그 본문에 없다고 보이는 댓글 속 "자동 격리 임계값" 등은 신뢰 불가라 제외.

**출처**
- https://abseil.io/resources/swe-book/html/ch23.html (원문)
- https://abseil.io/resources/swe-book/html/ch20.html (원문)
- https://abseil.io/resources/swe-book/html/ch11.html (원문)
- https://homes.cs.washington.edu/~rjust/publ/google_coverage_fse_2019.pdf (원문, PDF 직접)
- https://research.google/pubs/code-coverage-at-google/ (원문, 초록)
- https://testing.googleblog.com/2020/08/code-coverage-best-practices.html (2차)
- https://testing.googleblog.com/2016/05/flaky-tests-at-google-and-how-we.html (플래키 수치는 2차)
- SAST·의존성·비밀·라이선스·크기·접근성: 확인 못 함

---

### 2. Meta
**PR(diff) 단계**: 코드가 빌드되고 일부 테스트를 통과하면 정적 분석기들이 봇으로 diff에 댓글. Infer(Java/ObjC/C++), Zoncolan(Hack 보안 분석)이 diff 시점에 동작. (원문 확인, PDF 직접)
**숫자**
- Infer를 배치로 돌릴 때 수정률 0%, diff 시점으로 바꾸자 70% 이상(같은 분석기, 같은 오탐률, 오탐 20% 미만 추정). (원문 확인)
- Zoncolan diff 처리는 평균 15분 이내. 전체 Hack 코드(1억 줄 이상) 전체 분석은 30분 이내(원문 요약). Zoncolan action rate 80% 이상. (원문 확인)
- 2015년 논문에서 Infer diff 코멘트 "10분 이내"는 2차 출처(검색 스니펫).
**미루는 것**: 일부 분석은 배치로도 돌지만 효과는 diff 시점이 압도적. 전체 분석은 diff에서 못 돌려 증분·모듈형 분석만 diff에서 실행. (원문 확인)
**커버리지·플래키·머지 큐·린트·타입·SAST 외 항목**: 확인 못 함.
**출처**: https://cacm.acm.org/magazines/2019/8/238344-scaling-static-analyses-at-facebook/pdf (403이라 직접 못 열고) / https://discovery.ucl.ac.uk/10084236/1/O%27Hearn%20AAM%20scaling-static-analysis-at-facebook.pdf (원문 확인, PDF 직접)

---

### 3. Shopify
**PR**: 테스트 선택 — 변경과 연결된 테스트만 실행(브랜치에서 추가·수정한 테스트, 매핑 이후 바뀐 부분 포함). 매핑되지 않는 파일(YAML·JSON 등) 변경은 전체 테스트. 전체 스위트는 개발자 요청 시 가능(PR의 2% 미만이 요청). (원문 확인)
**머지 뒤로 미루는 것**: 모든 배포 커밋에서 전체 스위트를 비동기로 실행(PR 머지는 그 완료를 기다리지 않음), 동적 분석도 배포 커밋마다 비동기. Sorbet 타입 검사와 카나리 배포를 안전장치로 언급. (원문 확인)
**숫자**
- 목표: 코어 모노리스 CI를 p95 10분 이내. 결과: p95 45분 → 18분(목표 미달). 시간의 68%가 테스트 전 준비 오버헤드. (원문 확인)
- 테스트 15만 개 이상, 전체 실행 30~40분. 선택률 약 60%, 빌드의 약 40%는 테스트 20% 미만 실행, 실패 재현율 99.94%, 컴퓨트 약 25% 절감. 전체 테스트 안 도는 빌드 비율 45%→60% 이상, 안정성 88%→97%. (원문 확인)
- 머지 큐(Shipit): 큐에 넣은 PR은 필요한 CI가 끝나면 병합. 기준에서 멀어진 PR은 거절. 자문적(우회 가능). 코어 앱 PR의 90% 이상이 사용. 큐 대기 시간 수치는 없음. (원문 확인)
**플래키**: 불가피 인정, 실패 시 재시도. 전체 스위트가 main에서 실패한 테스트는 자동 비활성화하고 코드 소유자에게 알림. (원문 확인)
**출처**: https://shopify.engineering/faster-shopify-ci ; https://shopify.engineering/spark-joy-by-running-fewer-tests ; https://shopify.engineering/introducing-the-merge-queue (모두 원문 확인). 가상 큐로 대기를 시간→분으로 줄였다는 Graphite 사례(https://graphite.com/customer/shopify-merge-queu)는 2차.
커버리지·SAST 등: 확인 못 함.

---

### 4. Stripe
**PR**: Selective Test Execution — 약 5천만 줄 Ruby 모노레포, 테스트 약 120만 단위. 변경 파일과 겹치는 테스트만 실행. 빌드당 평균 Ruby 스위트의 약 5%, 중앙값 0.5%, 보통 "수백 개"만 실행. 이전에 실패한 테스트는 항상 재실행. 디렉터리 글로빙을 쓰는 테스트(코드 건강·린트 성격)는 항상 선택(mandatory). 루트 스코프 파일 변경은 전체 테스트. RuboCop·YAML lint는 변경 파일만 검사. 빌드는 병렬로 "몇 분" 내 목표, 주당 약 5만 빌드, 전체 대비 컴퓨트 10% 미만. (원문 확인)
**머지 뒤·플래키·커버리지·머지 큐 등**: 원문에 없음 = 확인 못 함. (검색에서 Stripe 플래키 전용 글은 못 찾음)
**출처**: https://stripe.dev/blog/selective-test-execution-at-stripe-fast-ci-for-a-50m-line-ruby-monorepo

---

### 5. Uber (SubmitQueue)
- 머지 전에 컴파일·단위 테스트·UI 테스트 등 모든 빌드 단계가 통과해야 mainline "green". 투기적 빌드 그래프로 병렬 검증. 2019 논문에서 SubmitQueue 이전 iOS mainline은 52%만 green(2차). 후속 논문(2025): 자원 사용 약 53%, CPU 44%, p95 대기 37% 감소(Go·iOS·Android 모노레포). (원문 확인(PDF 직접) 중 초록·요약부; 52%는 2차)
- 플래키·린트·커버리지·목표 분 수: 확인 못 함. (Uber 플래키 자동 비활성화 글은 검색 요약만 봄 = 2차)
**출처**: https://arxiv.org/pdf/2501.03440v2 ; https://www.uber.com/blog/research/keeping-master-green-at-scale (2차) ; https://www.uber.com/en-US/blog/flaky-tests-overhaul/ (2차)

---

### 6. GitHub 자체 / 머지 큐
- 자사 모노레포는 머지 큐가 유일한 출입구. 월 500명 이상이 약 2,500 PR 병합, 평균 배포 대기 33% 감소, 이전 "train" 제한 15건 → 30건 이상 가능, 큐 도입 전까지 3만 PR·450만 CI 실행. 충돌·실패 PR은 자동 제거. 큐에서 돌리는 검사 종류, CI 시간, 플래키: 글에 없음 = 확인 못 함. (원문 확인)
- 제품 문서: 큐에 들어갈 때 `merge_group` 이벤트 워크플로우가 필요, 없으면 필수 체크가 안 올라와 병합 실패. Build concurrency 1~100, 상태 체크 타임아웃·병합 크기 설정. 기본값은 문서에 명시 없음. (원문 확인)
**출처**: https://github.blog/engineering/engineering-principles/how-github-uses-merge-queue-to-ship-hundreds-of-changes-every-day ; https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue

---

### 7. Airbnb
- 웹 모노레포 CI: 빌드 큐를 Required(병합 차단)/Optional(비차단) 등으로 나눔. iOS: 병합 전 포괄적 CI 잡을 돌려 main 안정 유지. 예전 테스트 글: 모든 병합 브랜치는 통과하는 테스트 스위트를 가져야 함. 전부 검색 스니펫 = 2차 출처(Medium 403으로 원문 열람 실패). 숫자 기준 확인 못 함. Evergreen(Airbnb 머지 시스템)은 Uber 논문 참고문헌에서만 언급 확인.
**출처**: https://medium.com/airbnb-engineering/adopting-bazel-for-web-at-scale-a784b2dbe325 ; https://medium.com/airbnb-engineering/flexible-continuous-integration-for-ios-4ab33ea4072f (모두 2차)

### 8. Spotify
- 2019 글(원문 확인): 속도·플래키 표를 보여 주는 것만으로 플래키율 6% → 4%(2개월). Flakybot: PR에서 호출해 병합 전 플래키 여부 확인. 정식 플래키 정책·CI 차단 규칙은 글에 없음. 2025 글(2차): 코딩 에이전트가 플래키 테스트를 끄는 문제를 LLM 판정자로 막음.
**출처**: https://engineering.atspotify.com/2019/11/test-flakiness-methods-for-identifying-and-dealing-with-flaky-tests

---

### 9. 한국 회사
**토스(toss.tech)**: 모노레포(서비스 200개 이상, PR 하루 평균 60건 이상)에서 "git push부터 배포까지 5분 유지"가 목표. 변경된 서비스마다 CircleCI 동적 설정으로 독립 VM 병렬 빌드(2개 서비스 기준 30분 → 6분), 매일 오전 7시에 저장소를 미리 받은 Docker 베이스 이미지(체크아웃 36분 → 증분 22초). 린트·타입·테스트 구성은 글에 없음 = 확인 못 함. (원문 확인) https://toss.tech/article/monorepo-pipeline

**우아한형제들**
- 서버 테스트 글(2020년대 초): 기능 브랜치의 하위 브랜치 병합 시 단위 테스트만, master/main 병합 시 통합 테스트까지, 운영 배포는 단위·통합 통과 필수. 커버리지 수치 기준 없음("예상보다 낮을 때" 신호로만 사용). (원문 확인, PR이 아니라 브랜치 병합 기준으로 서술) https://techblog.woowahan.com/14874/
- 디자인 시스템 시각 회귀: MR 이벤트로 시작된 파이프라인에서만 Playwright 실행, 통과해야 병합 가능 상태, 의도된 변경은 수동 잡으로 스냅샷 갱신, MR별 리포트 미리보기 URL. (원문 확인) https://techblog.woowahan.com/17081/
- JaCoCo 글(2020): 브랜치 커버리지 0.90은 예시값, 저자 팀이 기준 미달 시 배포 막고 기준을 점진 상향한다고 서술(회사 규정 아님). (원문 확인) https://techblog.woowahan.com/2661/

**LINE(LY)**: 2020 LINE 미디어 플랫폼 글: PR 생성 시 단위 테스트·설정 검증 등 통합 테스트 제외 검증은 약 3분 이내, 통합 테스트 리포트는 8분 이내 목표(병렬화로 약 1/10). 광고 서버 팀은 단위 테스트 실패 PR 병합 불가 규칙(검색 스니펫 = 2차). (3분/8분은 원문 확인) https://engineering.linecorp.com/ko/blog/server-side-test-automation-journey-3/ ; 광고 서버 글 https://engineering.linecorp.com/ko/blog/line-ads-devops-culture/ (2차)

**카카오**: tech.kakao.com에서 PR CI·품질 게이트 글을 못 찾음 = 확인 못 함. (검색에서 AI 코드 리뷰/정적 분석 글 posts/732·733이 나왔으나 CI 게이트 내용은 열람하지 않음. Kakao AI-native showcase 페이지는 외부 요약)
**당근(medium.com/daangn)**: CI 품질 게이트 전용 글 못 찾음 = 확인 못 함. (검색 스니펫: 데이터 파이프라인 저장소에서 PR별 독립 Airflow 환경 배포 = 미리보기 환경, 2차)

---

### 검색 한계
WebSearch는 US 한정이며 한국어·Medium 검색 품질이 낮았음. Medium(Airbnb)은 403. Meta CACM 원문도 403이라 UCL PDF로 대체.

---

# 부록 B. 프로젝트 유형별 대표 오픈소스의 PR CI

## 프로젝트 유형별 대표 OSS의 PR CI 조사 노트

조회일: 2026-12-01. 방법: `gh api repos/<owner>/<repo>/contents/.github/workflows` 로 목록을 받고 각 파일을 raw로 읽었다. 아래 "원문 확인"은 직접 읽은 파일만 뜻한다. URL 형식은 `https://github.com/<owner>/<repo>/blob/<기본브랜치>/<경로>`.
기본브랜치: flutter/packages=main, VGV=main, immich=main, AppFlowy=main, bluesky=main, mattermost-mobile=main, expo=main, cal.com=main, excalidraw=master, cli/cli=trunk, gitea=main, grafana=main, supabase=master, nest=master, alt-tab=master, CotEditor=main, Ice=main, Sparkle=2.x, scorecard=main, starter-workflows=main.

공통 주의: 워크플로 파일 안에 없는 설정(브랜치 보호의 필수 검사 목록, Vercel Git 연동, Codecov 앱 등)은 이 조사로 확인할 수 없다. 그런 것은 "확인 못 함"으로 적었다.

---

### 1. Flutter 앱·모노레포

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| flutter/packages | GitHub Actions에는 CI 없음(라벨러·릴리스·no-response만). 실제 PR CI는 LUCI(`.ci.yaml`) 타깃 94개: repo_checks(포맷·라이선스·README 스니펫·publish-check), analyze(master/stable/downgraded/legacy N-1·N-2, pathified), dart_unit_test 샤드(vm·web·wasm), Android/iOS/macOS/Linux/Windows 전체 빌드 + 플랫폼 테스트, 커스텀 패키지 테스트, 안드로이드 에뮬레이터 테스트 | `presubmit: false`가 붙은 타깃 15개(`grep -c`; android_platform_tests stable 샤드, Linux_desktop platform_tests stable, macos_platform_tests stable 등)는 PR에서 안 돌고 post-submit에서만. 릴리스는 `release.yml`, `batch_release_pr.yml`(schedule 있음) | 커버리지는 `coverage_checks`가 `bringup: true`(아직 필수 아님)로 시험 중. 기준값은 패키지별 `custom_coverage_minimums.yaml`(예: camera_android_camerax 18.3, 옵트인한 패키지만) | 원문 확인: `.ci.yaml`, `.ci/targets/repo_checks.yaml`, `analyze.yaml`, `dart_unit_tests.yaml`, `coverage_checks.yaml`, `script/configs/custom_coverage_minimums.yaml`, `script/tool/lib/src/coverage_check_command.dart`(앞부분). https://github.com/flutter/packages/blob/main/.ci.yaml |
| VeryGoodOpenSource/very_good_workflows | `ci.yml`(pull_request): 템플릿 자체 검증. 재사용 워크플로 `flutter_package.yml`/`dart_package.yml` 단계는 checkout, Flutter 설치(캐시), `very_good packages get`, `dart format --set-exit-if-changed`, `flutter analyze`, (옵션) bloc lint, (옵션) cognitive complexity, `very_good test --coverage --min-coverage`. 윈도 러너 검증 잡도 있음 | schedule 없음. `*_pub_publish`, `release_please`, `pana`(pub 점수), `license_check`, `spell_check`, `semantic_pull_request` 는 별도 템플릿 | **`min_coverage` 기본값 100**, `show_uncovered` 기본 true, `test_optimization` true, `--test-randomize-ordering-seed random`, 복잡도 임계값 기본 15(`fail_on_increase` 기본 false) | 원문 확인: `.github/workflows/flutter_package.yml`, `ci.yml`, `dart_package.yml`(min_coverage 기본값). https://github.com/VeryGoodOpenSource/very_good_workflows/blob/main/.github/workflows/flutter_package.yml |
| immich-app/immich (mobile 포함) | `test.yml` + `static_analysis.yml`: `pre-job`이 변경 경로를 보고 `should_run` 산출, 잡 단위 `if`로 생략. 잡: mobile-unit-tests(`mise //mobile:test`), Dart analyze+format(`static_analysis.yml`), server/web/cli/ml 단위·medium 테스트, e2e(서버·CLI, 웹 Playwright, ML), openapi 클라이언트 최신 여부, SQL 스키마 최신 여부, 마이그레이션 순서, shellcheck, `.github` 서식, i18n, Docker 빌드, zizmor(`org-zizmor.yml`) | 확인: `codeql-analysis.yml`만 schedule(주 1회, javascript·python 언어만; Dart 없음). 모바일 빌드(`build-mobile.yml`)는 workflow_call로 릴리스·fdroid 쪽에서 호출 | 모바일 커버리지 기준값은 확인 못 함(워크플로에 codecov/임계값 없음). 번들·Lighthouse·시각 회귀 없음 | 원문 확인: `test.yml`, `static_analysis.yml`, `codeql-analysis.yml`, `check-openapi.yml`, `migration-order.yml`, `docker.yml`(상단), `org-zizmor.yml`, `preview-label.yaml`(상단). https://github.com/immich-app/immich/blob/main/.github/workflows/test.yml |
| AppFlowy-IO/AppFlowy | `flutter_ci.yaml`: pull_request에 **paths 필터**(rust-lib·appflowy_flutter·resources 등), 초안 PR 제외(`draft != true`), 잡: unit_test(`cargo make dart_unit_test`), cloud_integration_test, integration_test 9개 샤드. `rust_ci.yaml`: `cargo fmt --check`, `cargo clippy -D warnings`, 테스트. `ios_ci.yaml`(macos, paths 필터, 시뮬레이터 통합 테스트), `commit_lint.yml`, `docker_ci.yml` | `rust_coverage.yml`은 push(main)에서만 실행. `release.yml`. schedule 없음. `mobile_ci.yml`은 수동(Codemagic 호출) | 커버리지 임계값 확인 못 함. `flutter analyze` 단계는 워크플로에서 직접 보이지 않음(cargo make 안일 수 있어 확인 못 함) | 원문 확인: `flutter_ci.yaml`, `rust_ci.yaml`, `rust_coverage.yml`, `ios_ci.yaml`, `mobile_ci.yml`, `commit_lint.yml`, `docker_ci.yml`(상단). https://github.com/AppFlowy-IO/AppFlowy/blob/main/.github/workflows/flutter_ci.yaml |

Flutter 소결: (a) 템플릿형(VGV)은 포맷→분석→테스트+커버리지 100 이 기본. (b) 실제 큰 앱·모노레포는 경로 필터로 잡을 줄이고 e2e를 샤딩. (c) 커버리지 숫자를 강제하는 대표는 VGV뿐이고, flutter/packages는 옵트인 패키지에만 최솟값, 시험 단계.

---

### 2. React Native·Expo

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| bluesky-social/social-app | `lint.yml`: node 버전 일치 검증, 린트 매트릭스 7개(lint, intl:lint, prettier, lexicons:verify, typecheck ios/android/web), 테스트 4샤드(+bskyogcard 테스트), **집계 잡 2개**(`linting-summary`, `testing-summary`; 둘 다 `if: always()` 확인). `pull-request-commit.yml`: 웹 번들 크기 비교 + 브라우저 지원 검사(포크 PR 제외). `golang-test-lint.yml`(bskyweb), `verify-pnpm-lock.yml`(pnpm-lock 수동 편집 금지), `asset-notices.yml`, `icons.yml`(paths), `zizmor.yml`(paths `.github/**`), `claude-review.yml` | `nightly-e2e.yml`: **Maestro E2E iOS·Android를 매일 04:00 UTC**(PR에서는 안 돌림). `nightly-changelog`, `nightly-update-source-languages` | 번들 크기는 base 대비 diff를 PR에 보고(실패 임계값은 확인 못 함) | 원문 확인: `lint.yml`, `pull-request-commit.yml`(앞 120줄), `golang-test-lint.yml`, `nightly-e2e.yml`, `zizmor.yml`, `verify-pnpm-lock.yml`, `icons.yml`, `asset-notices.yml`. https://github.com/bluesky-social/social-app/blob/main/.github/workflows/lint.yml |
| mattermost/mattermost-mobile | `ci.yml`: lint-typecheck(`npm run check`, i18n 검사), detox-lint-typecheck, android-unit-test(gradle), test(jest; PR에서는 **커버리지 비교 액션**). `codeql-analysis.yml`(trigger의 push·pull_request가 `branches: [master]`로 되어 있으나 기본 브랜치는 main이라 PR 실행 여부는 확인 못 함; 주 1회 schedule은 확실). `pr-test-analysis.yml`(Claude 기반 테스트 분석). `validate-intune-clean.yml`(paths) | 앱 빌드는 PR에 `Build Apps for PR` 라벨을 붙일 때만(`build-pr.yml`). E2E(detox·maestro)는 라벨·수동·디스패치로 호출. `beta`/`release` 빌드 별도. CodeQL는 schedule 주 1회 | 커버리지: main 대비 **1%p 이상 하락하면 PR에 경고**(실패 아님, 액션 주석). 절대 기준값은 확인 못 함 | 원문 확인: `ci.yml`, `.github/actions/test-coverage/action.yml`, `build-pr.yml`, `codeql-analysis.yml`, `e2e-detox-pr.yml`, `pr-test-analysis.yml`(상단). https://github.com/mattermost/mattermost-mobile/blob/main/.github/workflows/ci.yml |
| expo/expo | 워크플로 61개, 거의 전부 **워크플로 수준 `paths:`(YAML 앵커로 push·PR 공유)**. `sdk.yml`: PR에서는 `turbo run build typecheck test --affected`(변경 패키지만), lint·format은 변경 범위만. 그 외: cli, expotools, fingerprint, ios/android unit tests, swift-format(swift 파일 paths), native-component-list, test-suite(e2e, Maestro), validate-prod-bundles, create-expo-app/module, docs, development-client e2e | **`sdk.yml`은 매일 14:00 UTC에 전체 패키지 `build typecheck depscheck test lint format` 실행(PR은 affected만)**. RN nightly(`test-react-native-nightly` 매일 03:00, `test-suite-nightly` 토 10:00), cli·fingerprint·ios-static-frameworks 야간. `publish-packages`도 schedule | 숫자 기준 없음. 동시성 그룹+cancel-in-progress 일관 적용 | 원문 확인: `sdk.yml`, `cli.yml`, `expotools.yml`, `fingerprint.yml`, `ios-unit-tests.yml`, `android-unit-tests.yml`, `swift-format.yml`, `native-component-list.yml`, `test-suite.yml`, `validate-prod-bundles.yml`, `test-suite-nightly.yml`, `test-react-native-nightly.yml`(on·잡 이름·일부 단계), 나머지는 목록과 키워드 grep만. https://github.com/expo/expo/blob/main/.github/workflows/sdk.yml |

RN 소결: 타입체크·린트·jest는 전원. 모바일 E2E는 PR이 아니라 야간(bluesky)·라벨(mattermost)·경로 필터(expo)로 미룸. 번들 크기는 bluesky만 PR에서 측정.

---

### 3. 웹 프론트엔드(앱 레포)

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| calcom/cal.com | `pr.yml`(pull_request_target): **trust-check**(외부 기여자는 `run-ci` 라벨 필요) → **prepare**(`dorny/paths-filter`로 md/mdx만 바뀌었는지 판정, prisma/api-v2 변경 판정, `run-e2e` 라벨 확인) → 잡 단위 `if`: type-check, lint, unit-test, api-v2-unit-test, security-audit(`yarn npm audit --severity critical` 실패), prisma 마이그레이션 검사. 빌드·통합·E2E(Playwright 샤드)는 **`ready-for-e2e` 라벨이 있을 때만 실행**(prepare의 `run-e2e` 출력이 이 라벨 유무). 마지막 `required` 집계 잡은 코드 변경이 있으면 build·e2e 등이 `success`여야 통과하므로, 라벨이 없어 E2E가 skipped면 **필수 검사가 실패 상태로 남는다**(= 라벨이 "E2E 돌려도 좋다"는 수동 게이트). 필수 검사 이름은 `required` 하나(rules API로 확인). `all-checks.yml`은 `merge_group`에서 전부 실행 | `cron-*.yml`(운영 크론 11개). `performance-tests.yml`은 release·수동(k6). `nextjs-bundle-analysis.yml`(main push + PR에서 workflow_call, 주석은 `nextjs-bundle-analysis-annotation.yml`) | 번들 예산: 주석 파일에 `budget` 옵션 설명만 있고 실제 값은 확인 못 함. Lighthouse·Chromatic·스크린샷 시각 회귀는 워크플로에 없음(테스트 코드 안 `toHaveScreenshot`는 읽지 않아 확인 못 함). 미리보기 배포는 워크플로에 없음(Vercel Git 연동 여부 확인 못 함) | 원문 확인: `pr.yml`(trust-check 로직, prepare, 잡 목록, 마지막 집계), `all-checks.yml`, `security-audit.yml`, `unit-tests.yml`, `lint.yml`, `e2e.yml`(상단), `nextjs-bundle-analysis.yml`, `performance-tests.yml`(상단). https://github.com/calcom/cal.com/blob/main/.github/workflows/pr.yml |
| excalidraw/excalidraw | `lint.yml`(`yarn test:other`), `test-coverage-pr.yml`(`yarn test:coverage` + vitest 커버리지 보고 액션), `size-limit.yml`(`size-limit-action`으로 패키지 번들 크기 검사), `semantic-pr-title.yml`, `cancel.yml`. `test.yml`은 **master push에서만**(PR에서는 위 커버리지 잡이 테스트를 대신함) | schedule 없음. 릴리스: autorelease, docker 빌드·배포, sentry-production, locales-coverage(push) | **size-limit**: `dist/excalidraw.production.min.js` 340 kB, locales 290 kB, `vendor-*.js` 900 kB. **vitest 임계값**: lines 60 / branches 70 / functions 63 / statements 60. E2E·스크린샷·Lighthouse 없음 | 원문 확인: `size-limit.yml`, `test-coverage-pr.yml`, `lint.yml`, `test.yml`, `locales-coverage.yml`, `packages/excalidraw/.size-limit.json`, `vitest.config.mts`(thresholds). https://github.com/excalidraw/excalidraw/blob/master/.github/workflows/size-limit.yml |
| (참고) grafana/grafana 프런트엔드 | `pr-bundle-size.yml`, `pr-frontend-unit-tests.yml`, `pr-e2e-tests.yml`(Playwright 샤드, **storybook 테스트**), `storybook-a11y.yml`, 배포 미리보기(`deploy-frontend-preview.yml`: `deploy-frontend-preview` 라벨이 있을 때만; storybook 미리보기도 별도) | `frontend-perf-tests.yaml` **매시간**, `report-frontend-coverage-to-bench.yaml` 매일 | **`MAX_BUNDLE_SIZE_INCREASE: 51200`(바이트, 50KiB 증가 한도)** | 원문 확인: `pr-bundle-size.yml`(env), `pr-e2e-tests.yml`, `pr-frontend-unit-tests.yml`, `frontend-perf-tests.yaml`, `report-frontend-coverage-to-bench.yaml`, `deploy-frontend-preview.yml`(상단). https://github.com/grafana/grafana/blob/main/.github/workflows/pr-bundle-size.yml |
| (참고) supabase/supabase Studio | 아래 5번 참조 | | | |

웹 소결: 앱 레포 두 곳 모두 Lighthouse CI·Chromatic·Percy는 **없음**(워크플로 grep 결과 전 레포 0건). 번들 크기 예산은 excalidraw(고정 kB), grafana(증가 50KiB), bluesky(비교 보고) 세 곳이 함. 미리보기 배포는 라벨을 붙일 때만(grafana, expo docs) 또는 워크플로 밖.

---

### 4. Go 백엔드

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| cli/cli | `go.yml`: `go test -count=1 -race -tags=integration ./...` + 빌드, **3 OS 매트릭스**(ubuntu·windows·macos), integration-tests 3 OS. `lint.yml`(paths: `**.go`, go.mod 등): `go mod tidy -diff`, `go fix -diff`, **golangci-lint**(버전 파일 고정), 라이선스 생성 검사, **`govulncheck` 잡(PR에서 소스 모드로 실행, 취약점이 나오면 실패)**. `codeql.yml`(PR, paths-ignore md, 주 1회 schedule) | `govulncheck.yml`: **매일 00:00 UTC**, SARIF를 업로드(PR 아님; PR용 차단 검사는 `lint.yml`의 govulncheck 잡이 따로 함). `bump-go.yml` 매일. `acceptance.yml`은 수동(실제 GitHub 조직 대상). 릴리스 `deployment.yml` | `-race` 사용. 커버리지 기준 없음. DB 통합 테스트는 해당 없음(CLI) | 원문 확인: `go.yml`, `lint.yml`, `govulncheck.yml`, `codeql.yml`, `bump-go.yml`, `acceptance.yml`. https://github.com/cli/cli/blob/trunk/.github/workflows/go.yml |
| go-gitea/gitea | `files-changed.yml`(재사용, `dorny/paths-filter`가 backend/frontend/docs/actions/templates/docker/swagger/yaml/json/e2e/shell 출력) → `pull-compliance.yml`(lint-backend = `make lint-backend`(Makefile상 `lint-go lint-editorconfig`; golangci-lint는 `lint-go` 안일 것으로 추정, 미확인), lint-on-demand, checks-backend, frontend, 다중 OS 크로스 빌드), `pull-db-tests.yml`(**PostgreSQL 샤드 2개, MySQL, MSSQL, SQLite 서비스 컨테이너로 integration+migration 테스트**, unit은 `GOTEST_FLAGS: -race -timeout=20m` + elasticsearch·meilisearch·redis·azurite·rustfs), `pull-e2e-tests.yml`(Playwright), `pull-docker-dryrun.yml`. 세 개(compliance·db-tests·e2e)에 **`merge_group` 트리거**. `merge-group.yml`: 머지 큐 커밋에서 필수 검사 `giteabot/lgtm`를 `run: "true"`로 보고 | `release-nightly`(12시간마다), cron-licenses·translations·renovate, cache-prune | `-race` 사용, 서비스 이미지는 sha256 다이제스트 고정. 커버리지·govulncheck·CodeQL·trivy 없음(워크플로 grep 0건) | 원문 확인: `files-changed.yml`, `pull-compliance.yml`, `pull-db-tests.yml`, `pull-e2e-tests.yml`, `pull-docker-dryrun.yml`, `merge-group.yml`, `release-nightly.yml`(상단). https://github.com/go-gitea/gitea/blob/main/.github/workflows/pull-db-tests.yml |
| grafana/grafana | 105개 워크플로. 거의 모든 PR 워크플로에 `detect-changes` 잡(`.github/actions/change-detection`)으로 변경 범위 판정 후 잡 단위 `if`. 백엔드: `backend-unit-tests.yml`(샤드 매트릭스, 엔터프라이즈 포함), `pr-test-integration.yml`(paths + sqlite·mysql·postgres 통합 잡(3종 모두 확인), testcontainers), `go-lint.yml`(golangci-lint + gofmt), `govulncheck.yml`(PR, paths `**/*.go`·go.*), `trufflehog.yml`(PR, `--results=verified`), `actionlint.yml`, `shellcheck`, swagger-gen·k8s codegen·go-workspace·proto breaking 검사 | schedule: frontend-perf-tests 매시간, release-build 평일, relyance-scan, coverage-to-bench 매일 등 | 번들 +50KiB 한도(위). `-race` 플래그는 워크플로에서 확인 못 함(스크립트 `scripts/ci/backend-tests/*` 안은 읽지 않음) | 원문 확인: `govulncheck.yml`(상단), `go-lint.yml`(상단), `backend-unit-tests.yml`(detect-changes·샤드), `pr-test-integration.yml`(상단), `trufflehog.yml`, `pr-checks.yml`(상단), 그 외는 목록 grep. https://github.com/grafana/grafana/blob/main/.github/workflows/backend-unit-tests.yml |

Go 소결: golangci-lint는 3곳 모두. `-race`는 cli·gitea. govulncheck는 cli(PR의 `lint.yml` 잡 + 야간 SARIF 업로드)·grafana(PR, paths). CodeQL은 cli만. DB 통합 테스트는 서비스 컨테이너(gitea)·testcontainers(grafana).

---

### 5. Node/TypeScript 서버리스·백엔드

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| supabase/supabase (모노레포: Studio, 문서, pg-meta 등) | `typecheck.yml`(PR + **`merge_group`**: 케이스 위험 검사, `pnpm typecheck`, `pnpm lint`), `studio-unit-tests.yml`(**4샤드 + 집계 잡 `test` + coveralls**), `studio-lint-ratchet.yml`(경로 필터, lint 위반 수가 baseline보다 늘면 실패), `studio-knip.yml`(미사용 코드), `pg-meta-tests.yml`(paths `packages/pg-meta/**`), `studio-e2e-test.yml`(셀프호스팅 E2E), `zizmor.yml`(paths), `prettier`, `avoid-typos`, `validate-pr`, 문서·www·kb 테스트 | `studio-lint-ratchet-decrease.yml` 주 1회(baseline을 내림), `lint-ratchet-decrease.yml`, 문서 인덱싱·동기화 schedule, `publish_image` | 숫자: lint ratchet baseline(파일 안 값은 읽지 않음). 커버리지는 coveralls 보고, 임계값 확인 못 함 | 원문 확인: `typecheck.yml`, `studio-lint-ratchet.yml`, `studio-unit-tests.yml`, `studio-e2e-test.yml`, `pg-meta-tests.yml`, `studio-knip.yml`, `zizmor.yml`, `studio-lint-ratchet-decrease.yml`, `authorize-vercel-deploys.yml`(상단). https://github.com/supabase/supabase/blob/master/.github/workflows/typecheck.yml |
| nestjs/nest (프레임워크 레포; 앱 대표로는 약함) | PR에서 도는 것은 `codeql-analysis.yml`(PR+주 1회 목요일)과 `pr-content-guard.yml`(악성 PR 패턴 탐지)뿐. 린트·테스트는 **CircleCI**(`.circleci/config.yml`: 빌드, `npm run test:types`, `npm run test:cov` 커버리지 수집, `npm run lint:ci`, `npm run test:integration`, 샘플 빌드, node 3버전; 앞부분 grep만 확인) | CodeQL 주 1회 | 확인 못 함 | 원문 확인: `codeql-analysis.yml`, `pr-content-guard.yml`, `.circleci/config.yml`(일부). https://github.com/nestjs/nest/blob/master/.circleci/config.yml |
| (보강) immich 서버(NestJS 앱) | 위 1번 immich 행의 server-unit-tests(`mise //server:ci-unit`), server-medium-tests(DB 포함), e2e(Docker compose로 서버+CLI), SQL 스키마 최신·마이그레이션 순서 검사 | | | |

Node 소결: 대표 서버 앱은 단위+medium(DB)+e2e(Docker compose) 3층 + 생성물(openapi·SQL) 최신 여부 검사. 서버리스 전용 대표는 찾지 못함(supabase는 도구 모노레포, nest는 프레임워크).

---

### 6. macOS·Swift 데스크톱 앱

| 레포 | PR 잡 | 야간·출시 잡 | 숫자 기준 | 출처 |
|---|---|---|---|---|
| lwouis/alt-tab-macos | **PR 트리거 없음**. `ci_cd.yml`은 `push: master`에서만: 생성 파일 최신 검사 → 버전 결정 → `run_tests.sh` → `build_app.sh` → 서명 인증서 설정(`codesign/setup_ci_master.sh`) → **`package_and_notarize_release.sh`(공증)** → appcast 갱신 → semantic-release → 릴리스 업로드 | 같은 파일이 곧 출시 파이프라인(PR 검사 없음). schedule 없음 | 없음 | 원문 확인: `ci_cd.yml`(전체 훑음). https://github.com/lwouis/alt-tab-macos/blob/master/.github/workflows/ci_cd.yml |
| coteditor/CotEditor | `test.yml`(push+PR): SwiftPM 패키지별 `swift test`(매트릭스), `xcodebuild test -scheme CotEditor`(**CODE_SIGN_IDENTITY=- 로 서명 없이**), Release 설치 빌드(`xcodebuild install`, ad-hoc 서명). `codeql.yml`은 **`workflow_dispatch`만**(자동 아님) | 없음 | 없음. SwiftLint·swift-format 워크플로 없음 | 원문 확인: `test.yml`, `codeql.yml`. https://github.com/coteditor/CotEditor/blob/main/.github/workflows/test.yml |
| jordanbaird/Ice | `lint.yml` 하나뿐: paths(`**/*.swift`, `.swiftlint.yml`) 필터로 SwiftLint(`norio-nomura/action-swiftlint`). 테스트·빌드 CI 없음 | 없음 | 없음 | 원문 확인: `lint.yml`. https://github.com/jordanbaird/Ice/blob/main/.github/workflows/lint.yml |
| sparkle-project/Sparkle | `ci.yml`(push·PR): Xcode 2버전 매트릭스(27.2, 26.6). `Distribution` 스킴 build-for-testing/test(`-enableCodeCoverage YES`), `UITests` 스킴, **PR에서만 `xcodebuild analyze`(정적 분석) 후 결과 PR 댓글**, Release 빌드, 산출물 업로드 | `create-draft-release.yml`은 수동(`make release`) | 코드 커버리지는 수집만, 임계값 없음 | 원문 확인: `ci.yml`, `create-draft-release.yml`(상단). https://github.com/sparkle-project/Sparkle/blob/2.x/.github/workflows/ci.yml |
| (보조) expo/expo | `swift-format.yml`: swift 파일 경로 필터 + `scripts/swift-format.sh`; `swift-abi-check.yml`; ios-unit-tests | | | 위 2번 |

macOS 소결: PR에서 하는 것은 "서명 없는 빌드+테스트"(CotEditor, Sparkle)와 SwiftLint(Ice)뿐. 서명·공증은 **PR이 아니라 master/릴리스 단계**(alt-tab은 push master에서 한 파이프라인으로 공증까지). 4곳 모두에서 PR용 공증·서명 검증 잡은 없음. swift-format은 expo만.

---

### 7. 참고 기준

#### 7-1. OpenSSF Scorecard (docs/checks.md, 직접 읽음)
https://github.com/ossf/scorecard/blob/main/docs/checks.md — 조회일 2026-12-01.
위험도와 "CI/워크플로 파일로 개선·검증할 수 있는가":

| 검사 | 위험도 | CI 관련 여부 |
|---|---|---|
| CI-Tests | Low | **직접 관련**. 최근 ~30 커밋의 CheckRun/Status 이름에 appveyor, buildkite, circleci, e2e, github-actions, jenkins, mergeable, test, travis-ci, woodpecker 중 하나가 들어가면 인정. "PR 머지 전에 테스트가 돈다"를 봄 |
| SAST | Medium | **직접 관련**. 최근 머지 PR에 CodeQL(github-code-scanning)/SonarCloud 흔적 또는 워크플로에 `github/codeql-action` 사용 |
| Dangerous-Workflow | Critical | **직접 관련**. `pull_request_target`/`workflow_run` + PR 코드 체크아웃, 컨텍스트·시크릿 로깅, 스크립트에 신뢰 불가 입력 |
| Token-Permissions | High | **직접 관련**. 워크플로 최상단 `permissions`를 읽기 전용으로, 쓰기는 잡 수준에서. (최상단 미정의지만 모든 잡 정의 시 1점 감점) |
| Pinned-Dependencies | Medium | **직접 관련**. `uses:`·Dockerfile·셸 스크립트의 의존성을 해시로 고정 |
| Vulnerabilities | High | 간접. OSV 서비스 기준 열린 취약점. `osv-scanner.toml`로 무시 가능. CI에서 osv-scanner로 막을 수 있음 |
| Dependency-Update-Tool | High | 설정 파일(Dependabot·Renovate) 존재 여부. 워크플로 아님 |
| Branch-Protection | High | 필수 상태 검사 등을 봄(일부 설정은 관리자 토큰 필요). CI와 연결되는 지점은 "필수 검사" |
| Code-Review | High | 간접(PR 리뷰 이력; 제목·위험도만 읽음) |
| Signed-Releases | High | 최근 릴리스 5개 자산에 `*.sig`, `*.asc`, `*.minisig`, `*.sigstore`, `*.intoto.jsonl` 등이 있는지 봄(릴리스 단계) |
| SBOM | Medium | 릴리스·파이프라인 산출물 |
| Fuzzing | Medium | OSS-Fuzz 등록, ClusterFuzzLite 배포, 언어별 퍼징 함수(Go fuzz, fast-check 등) 존재 여부(워크플로 필수는 아님) |
| Binary-Artifacts, CII-Best-Practices, Contributors, License, Maintained, Packaging, Security-Policy, Webhooks | 각각 Low~Critical | CI 워크플로와 직접 관련 없음(Packaging은 제목·위험도만 읽음) |

#### 7-2. GitHub starter workflows 보안 계열 (actions/starter-workflows/code-scanning, 직접 읽음)
https://github.com/actions/starter-workflows/blob/main/code-scanning/
- `codeql.yml`: on = push(기본·보호 브랜치) + pull_request + **schedule 주 1회**. 잡 권한은 `security-events: write`, `packages: read`, `actions: read`, `contents: read`. 언어 매트릭스, Swift만 macOS 러너.
- `dependency-review.yml`: on = **pull_request만**. `permissions: contents: read`(+ 댓글용 `pull-requests: write`). 문서 주석: "필수 검사로 지정하면 취약 패키지를 넣는 PR을 막는다". 선택 옵션 `fail-on-severity: moderate`, `deny-licenses`는 주석 처리됨.
- `osv-scanner.yml`: on = pull_request + **merge_group** + schedule + push.
- `scorecard.yml`: on = branch_protection_rule + schedule + push(기본 브랜치). **`permissions: read-all`** 최상단. PR에서는 안 돎(조건식에만 pull_request 언급).
- `trivy.yml`: push + pull_request + schedule(주 1회).
- 같은 디렉터리에 sonarcloud, snyk, semgrep, eslint, rust-clippy, hadolint 등 서드파티 템플릿 다수.

#### 7-3. 실사용 현황(이 조사에서 읽은 레포 한정, 워크플로 파일 grep)
- CodeQL(`codeql-action`): cli, CotEditor(수동), grafana(`actionlint.yml`에서 `codeql-action`을 쓰는 것만 확인, 소스 코드용 CodeQL 워크플로는 못 봄), immich, mattermost-mobile, nest.
- govulncheck: cli(PR `lint.yml` 잡 + 야간), grafana(PR).
- trufflehog: grafana(PR). gitleaks·trivy·osv-scanner·dependency-review: 읽은 앱 레포에서는 **0건**.
- zizmor(워크플로 보안 린트): bluesky, immich, supabase가 자체 워크플로 보유. grafana는 `actionlint.yml`(zizmor 문자열은 다수 파일에 있으나 ignore 주석인지 확인 못 함), gitea는 `make lint-actions`(Makefile 타깃, 내용은 읽지 않음).
- npm audit: cal.com만(critical 심각도만 실패).

---

### 8. 필수 검사와 경로 필터를 함께 쓸 때(집계 잡)

핵심 사실(일반 지식 + 이 조사에서 본 실제 처리 방식):
1. 워크플로 수준 `on.pull_request.paths`로 워크플로 전체가 안 돌면 그 검사는 "Expected — Waiting for status"로 영구 대기하여 필수 검사일 때 머지가 막힘. 반대로 **잡 수준 `if`로 건너뛴 잡은 "Skipped"로 통과 처리**되어 필수 검사를 만족함(일반 지식이며 GitHub 문서 페이지를 열어 확인하지는 않음. 단 아래 immich가 실증: 필수 검사 목록에 `if`로 skip될 수 있는 잡 이름이 들어 있음).
2. 그래서 대표 프로젝트는 다음 4가지 중 하나를 씀.

| 방식 | 레포 | 상세 |
|---|---|---|
| (a) 변경 감지 잡 + 잡 단위 `if` (집계 잡 없음) | gitea(`files-changed.yml`), grafana(`detect-changes`) | 워크플로 자체는 항상 시작, 개별 잡이 skipped. gitea는 큐 호환용으로 `merge-group.yml`이 필수 검사 이름 `giteabot/lgtm`을 머지 큐 커밋에 직접 "통과"로 보고 |
| (b) 변경 감지 + 마지막 집계 잡 `required` | cal.com | `prepare` 잡이 `dorny/paths-filter`로 md/mdx·docs 등만 바뀌었는지 판정(그런 PR은 집계 잡 조건이 거짓이라 통과). 코드 변경 PR에서는 `ready-for-e2e` 라벨이 없으면 E2E skipped → `!= success`로 집계 잡 실패. `if: always()`인 집계 잡이 "관련 잡이 success가 아니면 exit 1". `all-checks.yml`(merge_group)에서는 `contains(needs.*.result,'skipped')`도 실패 처리(큐에서는 건너뜀이 없어야 하므로). 외부 기여자 PR은 일부러 `exit 1`로 막고 `run-ci` 라벨 요구 |
| (c) 항상 도는 잡 안에서 단계 수준 필터 + 집계 | supabase `studio-unit-tests.yml`, `studio-e2e-test.yml` | 잡은 항상 실행되고 `dorny/paths-filter` 결과로 **단계**만 건너뜀. 샤드 4개를 `test` 잡 하나(`if: ${{ !cancelled() }}`)가 모아 단일 이름으로 보고. 그 뒤 coveralls |
| (d) 매트릭스·샤드 → 안정된 이름의 요약 잡 | bluesky(`linting-summary` 이름이 "Run linters", `testing-summary` 이름이 "Run tests"), immich(`success-check-e2e` + `immich-app/devtools/actions/success-check`) | 주석 원문 취지: "매트릭스 크기가 바뀌어도 브랜치 보호에서 같은 이름을 요구할 수 있게 함". 결과 판정은 `if`가 아니라 `run: test "$RESULT" = "success"`로 하여 표현식 오류로 조용히 건너뛰는 일을 막음. 잡에 `if: always()` |

2-1. **실제 필수 검사 목록(`gh api repos/<r>/rules/branches/<기본브랜치>`로 읽음, 2026-12-01)**:
   - immich: 24개. `Unit Test Mobile`, `Run Dart Code Analysis`, `Test Web`, `Test & Lint Server`, `Medium Tests (Server)`, `Lint Web`, `OpenAPI Clients`, `SQL Schema Checks`, `Verify migration ORDER`, `ShellCheck`, `Zizmor / zizmor`, `CodeQL`, `Analyze (python)`, `Analyze (javascript)`, `Docs Build`, 집계 잡 `End-to-End Tests Success`, 그 밖에 PR 제목·릴리스 라벨·승인 검사. 이 중 `Unit Test Mobile`·`Test Web`은 `pre-job` 출력으로 잡 수준 `if` 스킵되는 잡(원문 확인)이므로, **경로 때문에 skipped인 잡이 필수 목록에 있어도 구성상 머지가 막히지 않도록 설계된 것으로 보임**(실제 skipped PR로 검증하지는 않음). `strict`(최신 브랜치 요구)는 false.
   - cal.com: `required` 한 개.
   - supabase: 17개(Vercel 배포 7개 + validate-pr, `test (1)`, Studio Docker Build, misspell, typecheck, format, Docs E2E, verify-production-api-types, E2E tests 2개). strict=false.
   - mattermost-mobile: `e2e-test/detox-*`, `e2e-test/maestro-*` 5개(외부 상태 이름).
   - grafana: `policy-bot`, `license/cla`.
   - gitea, bluesky, expo, cli: rules API 결과 비어 있음. classic branch protection은 관리자 권한이 없어 404라 확인 못 함(없다는 뜻이 아님).
3. 경로 필터를 워크플로 수준에서 쓰는 곳(expo 전부, AppFlowy flutter_ci·rust_ci·ios_ci, supabase pg-meta-tests·studio-lint-ratchet·studio-knip, cli lint.yml, bluesky icons·zizmor, immich check-openapi): expo·cli·bluesky·gitea는 필수 검사 목록을 읽지 못해(위 2-1) 이 검사들이 필수인지 확인 못 함. immich의 워크플로 수준 `paths` 검사(`check-openapi.yml`)는 필수 목록에 없고(목록의 `OpenAPI Clients`는 `test.yml` 잡), supabase의 `studio-lint-ratchet`·`pg-meta-tests`도 필수 목록에 없음. 즉 **확인된 두 사례(immich·supabase)는 워크플로 수준 `paths` 검사를 필수로 지정하지 않음**.
4. 머지 큐(`merge_group`) 사용: gitea(compliance·db-tests·e2e + merge-group), cal.com(all-checks), supabase(typecheck), starter `osv-scanner.yml`. 읽은 나머지 레포는 0건. 큐를 쓰는 곳은 큐용 워크플로가 같은 검사 이름을 내도록 맞추는 장치를 둠.
5. 안전한 기본값(플러그인 설계용 시사점, 위 4방식에서 도출): 경로 필터는 "워크플로 `paths:`" 대신 "변경 감지 잡 → 잡 `if`" 또는 "단계 수준 필터"로, 필수 검사는 `if: always()` 집계 잡 하나만, 집계는 `run` 안에서 result를 단언(skipped 허용 여부를 명시: PR은 허용, merge_group은 불허 — cal.com 방식).

---

### 9. 유형별 "거의 전부 하는 것 / 일부만 하는 것" 요약표(읽은 레포 기준)

| 유형 | 거의 모든 대표가 PR에서 | 일부만 |
|---|---|---|
| Flutter | 포맷·분석·단위 테스트 | 커버리지 100 강제(VGV만, 기본값), 패키지별 최솟값(flutter/packages 시험 중), 통합 테스트 샤딩(AppFlowy), CodeQL(immich는 Dart 제외) |
| RN/Expo | 타입체크·린트·jest | 번들 크기 비교(bluesky), 커버리지 하락 경고(mattermost), 변경 패키지만 실행(expo), E2E는 PR이 아닌 야간/라벨 |
| 웹 | 린트·타입·단위 테스트 | size-limit(excalidraw), 번들 증가 한도(grafana), E2E는 `ready-for-e2e` 라벨 게이트(cal.com, 라벨 전에는 필수 검사 실패), 미리보기는 라벨 시에만, Lighthouse·시각 회귀는 0곳 |
| Go | golangci-lint, 테스트 | `-race`(cli·gitea), govulncheck(cli는 PR+야간, grafana는 PR), CodeQL(cli), DB 통합 다중 엔진(gitea), trufflehog(grafana) |
| Node/TS | 타입체크·린트·단위 | 샤딩+집계(supabase), lint ratchet(supabase), e2e(immich) |
| macOS | 서명 없는 빌드+테스트 또는 SwiftLint | analyze(Sparkle), swift-format(expo), 서명·공증은 master/릴리스에서만 |

---

# 부록 C. GitHub 요금과 기능 제약

## GitHub 요금·기능 제약 조사 (조회일 2026-12-01)

확인 수준: A = 공식 문서 본문 확인(페이지 원문을 직접 내려받아 문장 확인), B = 공식 changelog 확인 + 2차 출처 보조, C = 소스 코드/로컬 실행 확인, X = 확인 못 함.

### 1. GitHub Actions 요금
- 무료 플랜 월 포함량은 이제 분이 아니라 금액이다. 표: GitHub Free = 아티팩트 500 MB, 포함 컴퓨트 $12 USD/월, 캐시 10 GB/레포. 문서 문장: "The included compute usage is expressed as a monetary amount, not a fixed number of minutes". (A) https://docs.github.com/en/billing/concepts/product-billing/github-actions
  - 환산: $12 / $0.006 = 2,000분(표준 Linux 2코어 기준, 내 계산. 문서는 Enterprise $300 = 50,000분이라고만 예시).
- 분당 단가(배수 대신 단가로 표기): Linux 1코어 $0.002, Linux 2코어 x64 $0.006, Linux arm64 $0.005, Windows 2코어 $0.010, macOS 3·4코어 $0.062. (A) https://docs.github.com/en/billing/reference/actions-runner-pricing . Linux 2코어 대비 Windows 약 1.67배, macOS 약 10.3배(내 계산). 옛 문서의 "2배/10배" 배수 표기는 단가 표로 바뀜.
- 공개 레포: 표준 GitHub-hosted 러너는 무료이며 포함량을 소모하지 않는다. 셀프 호스티드도 무료. 단 larger runner는 공개 레포에서도 과금. (A) 위 billing 페이지: "The following usage remains free independently ... Standard GitHub-hosted runners in public repositories. Self-hosted runners. Larger runners are billed for public repositories."
- 2026 변경: 
  - 호스티드 러너 가격 최대 39% 인하, 2026-01-01 시행 (B). changelog https://github.blog/changelog/2025-12-16-coming-soon-simpler-pricing-and-a-better-experience-for-github-actions/ . 현재 단가표(Linux 2코어 $0.006)가 인하 후 값으로 보이나 인하 전 값과 직접 대조는 안 함.
  - 셀프 호스티드 $0.002/분 플랫폼 요금(2026-03-01 예정)은 "postponing ... to re-evaluate our approach"로 연기. 새 시행일 공지는 찾지 못함. 현재 billing 문서가 셀프 호스티드를 여전히 무료로 기재 (A). 즉 시행되지 않음.

### 2. 브랜치 보호 / 룰셋 / 필수 상태 검사
- 브랜치 보호: "available in public repositories with GitHub Free ... also available in public and private repositories with GitHub Pro, GitHub Team, GitHub Enterprise Cloud". (A) https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-protected-branches/about-protected-branches
- 룰셋: "available in public repositories with GitHub Free and GitHub Free for organizations, and in public and private repositories with GitHub Pro, GitHub Team, and GitHub Enterprise Cloud." (A) https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets
- 결론: 무료 개인 계정의 비공개 레포는 Pro 필요(보호·룰셋 모두 불가). 공개 레포는 둘 다 가능. 필수 상태 검사는 브랜치 보호/룰셋의 하위 기능이라 같은 조건. 푸시 제한(branch restrictions)은 개인 계정 레포에서 안 됨(조직의 공개 레포 또는 Team/Enterprise만). (A, about-protected-branches 문장)
- 필수 검사는 최근 7일 안에 해당 레포에서 성공한 이력이 있어야 목록에서 고를 수 있다; 최신 커밋 SHA에서 통과해야 함. (A) https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/collaborating-on-repositories-with-code-quality-features/troubleshooting-required-status-checks
- "Require branches to be up to date before merging"을 쓰려면 검사를 하나 이상 지정해야 효력이 있다. (A) creating-rulesets 페이지(WebFetch 요약).

### 3. 머지 큐
- "Pull request merge queues are available in any public repository owned by an organization, or in private repositories owned by organizations using GitHub Enterprise Cloud." (A) https://docs.github.com/en/pull-requests/how-tos/merge-and-close-pull-requests/merging-a-pull-request-with-a-merge-queue
- 개인 계정 소유 레포는 공개·비공개 모두 대상 아님(문서 문구가 조직 소유만 열거; 개인 계정 불가를 명시한 문장은 없음 = 문구에서 추론). 병합 큐는 와일드카드 브랜치 보호 규칙과도 못 씀.

### 4. 필수 검사와 경로 필터
- 워크플로가 paths/branches 필터나 커밋 메시지 스킵으로 안 돌면 대기 상태로 남음: "If a workflow is skipped due to path filtering, branch filtering, or a commit message, then checks associated with that workflow will remain in a "Pending" state. A pull request that requires those checks to be successful will be blocked from merging." (A) https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax (on.<push|pull_request>.paths 절). 같은 내용: troubleshooting-required-status-checks 페이지 "Avoid requiring workflows that can be skipped."
- 잡이 `if`로 skipped: "A job that is skipped will report its status as "Success". It will not prevent a pull request from merging, even if it is a required check." (A) https://docs.github.com/en/pull-requests/reference/status-checks . 성공으로 취급되는 상태는 success, skipped, neutral (A, troubleshooting 페이지).
- 주의: 잡 `needs` 의존 잡이 선행 실패로 skipped 되면 머지를 막지 않을 수 있다(troubleshooting 페이지 요약, A-요약 수준). 설계 시 항상 도는 집계 잡(`if: always()`)에 필수 검사를 건다.
- 실무: 워크플로 수준 `paths` 대신 항상 트리거하고 잡/스텝 수준에서 `if`나 변경 감지 스텝으로 거르면 pending 문제를 피함.

### 5. 보안 기능 (공개 / 무료 개인 비공개)
- CodeQL 코드 스캐닝: 공개 레포 가능. 문서: "Public repositories on GitHub.com; Organization-owned repositories on GitHub Team, Enterprise Cloud, or Server, with GitHub Code Security enabled." 무료 개인 비공개 = 불가(개인 소유 비공개 항목 없음). (A) https://docs.github.com/en/code-security/code-scanning/introduction-to-code-scanning/about-code-scanning . 별도로 CodeQL CLI를 Actions에서 직접 돌려 SARIF 업로드하는 방식은 이번에 확인 안 함(X).
- 비밀 스캐닝: 공개 레포는 자동·무료. 조직 소유 비공개는 Secret Protection 필요. 사용자 소유 비공개는 EMU가 있는 Enterprise Cloud에서만. 즉 무료 개인 비공개 = 불가. (A) https://docs.github.com/en/code-security/secret-scanning/introduction/about-secret-scanning
- 푸시 보호: 레포용은 Secret Protection 필요(무료 개인 비공개 불가). 사용자용 푸시 보호는 기본 켜짐이며 공개 레포로 푸시할 때 비밀을 막음(비공개 레포는 대상 아님). (A) https://docs.github.com/en/code-security/secret-scanning/introduction/about-push-protection
- Dependabot 알림: "available for organization-owned and user-owned repositories" 별도 유료 제품 언급 없음 → 공개·비공개 모두 가능. (A) https://docs.github.com/en/code-security/dependabot/dependabot-alerts/about-dependabot-alerts
- Dependabot 보안 업데이트: "All repositories on GitHub" → 둘 다 가능. (A) https://docs.github.com/en/code-security/dependabot/dependabot-security-updates/about-dependabot-security-updates
- dependency-review-action: 공개 레포 가능; 비공개는 조직 + Team + Code Security. 무료 개인 비공개 불가. (A) https://docs.github.com/en/code-security/supply-chain-security/understanding-your-software-supply-chain/about-dependency-review
- Dependabot 잡 자체의 러너는 무료(billing 페이지 "standard GitHub-hosted runners ... free for Dependabot", A).

### 6. gh pr checks (gh 2.91.0 로컬 + 소스)
- 검사가 하나도 없으면: stderr에 `no checks reported on the '<branch>' branch`, 종료 코드 1. cli/cli의 실제 PR 두 건으로 실행해 확인 (C). `--required`에서 필수 검사가 없으면 `no required checks reported on the '<branch>' branch`(소스 checks.go, C). 무료 개인 비공개 레포는 보호 규칙을 못 걸어 필수 검사가 없으므로 `--required`는 실패한다는 것은 내 추론.
- 종료 코드: 0 전부 통과, 1 실패 있음(또는 위 오류), 8 대기 중(`gh pr checks --help`의 "8: Checks pending", A/C). skipping 버킷은 실패·대기로 안 셈(소스 기준 Failed/Pending 카운트만 사용, C).
- `--watch`: 대기 중 검사가 0이 되면 종료(소스: counts.Pending == 0 이면 루프 탈출). `--fail-fast`를 주면 실패가 하나라도 생기면 즉시 종료. `--interval` 기본 10초. `--watch`는 `--json`과 못 씀. 종료 코드는 위 규칙. 처음 조회 때 검사가 아직 0개면(푸시 직후 경쟁) watch 진입 전에 "no checks reported"로 바로 exit 1 되는 점은 소스 구조상 그렇다고 보이며 실제 재현은 안 함(C-추정).
- 출처: https://cli.github.com/manual/gh_pr_checks , https://github.com/cli/cli/blob/trunk/pkg/cmd/pr/checks/checks.go

### 7. GitHub-hosted 러너 잡 시간
- 잡 실행 시간 한도 6시간(모든 GitHub-hosted 러너). 도달하면 종료·실패. 셀프 호스티드는 5일. (A) https://docs.github.com/en/actions/reference/limits
- `jobs.<job_id>.timeout-minutes` 기본값 360, 한도를 넘기면 러너 한도에서 취소됨. 스텝 `timeout-minutes` 최대 360. (A) https://docs.github.com/en/actions/reference/workflows-and-actions/workflow-syntax
- 큐 대기 24시간 후 자동 취소(위 limits 페이지).

### 확인 못 한 것
- 인하 전후 단가 직접 대조(1월 1일 인하 시행은 changelog 예고문 + 단가표 현재값으로만 확인).
- 개인 계정 머지 큐 불가를 명시한 문장(문구에서 추론).
- 셀프 호스티드 요금 재추진 일정(공지 못 찾음).
