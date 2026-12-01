---
name: ci
description: waypoint 레포에 CI를 만들거나 고칠 때 사용한다. CI 구축·CI 보강·CI 단계 올리기 스테이지, 블록 감지, 단계 판정, 자동 진행과의 약속, 검사 명령(scripts/check), PR CI 시간 예산, 기본 브랜치 검사 상태, 배포 트리거.
---

> 이 스킬은 `docs/waypoint/STATUS.md`가 있는 레포에서만 적용한다. 없으면 그 레포의 `docs/dlc/FRAMEWORK.md`(duty는 `waypoint/FRAMEWORK.md`)를 따른다.

레포의 CI는 공통 블록 하나와, 레포에 있는 구성 요소 블록(모바일 앱, 웹 앱, 서버·API, 데스크톱 앱, 콘텐츠·데이터, API 계약)을 조합해 만든다. 블록마다 초기·성장·성숙 단계의 검사가 있다.

- 블록 표, 품질 수준 표, 검사를 어디에 둘지: `${CLAUDE_PLUGIN_ROOT}/skills/ci/blocks.md`
- 출처, 조회일, 도구 버전, 미확인 사항: `${CLAUDE_PLUGIN_ROOT}/skills/ci/sources.md`
- 템플릿: `${CLAUDE_PLUGIN_ROOT}/templates/ci/`의 네 파일(「조합 절차」). Read로 읽어 Write로 복사한다. Bash 명령 안에서는 `${CLAUDE_PLUGIN_ROOT}`를 쓰지 않는다.

## 언제 쓰는가

아래 세 스테이지는 모두 Construction(2-x) 스테이지이고 이 스킬을 따른다. 중재자 없이 세션 하나로 진행할 때도 같다.

| 스테이지 | 만드는 때 | 하는 일 |
|---|---|---|
| CI 구축 | CI가 없는 레포에 코드가 생겼을 때 | 블록 감지, 단계 판정, PR 두 개 |
| CI 보강 | CI가 「약속」을 지키지 않거나, 지금 단계의 표준에 못 미칠 때 | 약속 위반(집계 잡 없음, 시간 상한 초과, 운영 배포가 머지에 붙음)을 먼저 고치고, 그다음 단계 표준과의 차이를 채운다 |
| CI 단계 올리기 | 「단계 판정」의 결과가 바뀌었을 때(예: 첫 출시가 머지됨) | 새 단계의 검사를 더한다 |

새 스테이지 후보를 고를 때 CI 스테이지는 이 순서로 다른 후보보다 앞에 둔다.
1. 약속 위반을 고치는 CI 보강. 자동 머지를 막고 있기 때문이다.
2. CI 구축.
3. CI 단계 올리기.
4. 단계 표준과의 차이를 채우는 CI 보강.

## 약속

모든 레포의 CI는 단계와 상관없이 다음을 지킨다. 이것이 지켜져야 자동 진행 모드(`/waypoint:auto`)가 그 레포에서 자동 머지를 할 수 있다.

1. **늘 도는 집계 잡.** 관문 워크플로는 `pull_request`마다 트리거되고, 워크플로 단위 `paths:`·`paths-ignore:`를 쓰지 않는다. 경로에 따라 건너뛸 잡은 변경 감지 잡의 출력과 잡별 `if`로 거른다. 집계 잡의 id와 이름은 `ci-ok`이고, `if: always()`로 돌며, 관문 잡을 모두 `needs`에 넣는다. 앞선 잡이 실패해서 뒤 잡이 건너뛰어진 경우를 놓치지 않도록 의존 사슬의 모든 잡을 넣는다. 집계 잡은 `run` 안에서 각 결과가 `success`나 `skipped`인지 단언하고, `failure`와 `cancelled`는 실패로 본다. 경로 필터로 돌지 않은 워크플로의 검사는 Pending으로 남고 `if`로 건너뛴 잡은 Success로 보고되므로, 이것이 지켜지면 경로 때문에 관문이 빠진 PR은 생기지 않는다. 다만 PR head 커밋 메시지에 `[skip ci]`·`[no ci]`·`skip-checks: true`가 있거나 PR에 머지 충돌이 있으면 GitHub가 `pull_request` 워크플로를 돌리지 않는다. 그래서 관문 워크플로가 있는 레포에서는 head 커밋에 `ci-ok`가 보고되어야 통과로 본다. 다른 앱의 검사(Vercel, codecov 등)만 보고된 PR은 통과가 아니다.
2. **PR CI 시간 예산.** 관문 워크플로가 시작해 `ci-ok`가 끝날 때까지 걸린 시간의 목표는 최근 10회 중앙값 10분 이하다. 상한은 15분이고 넘는 실행이 없어야 한다. 상한은 중재자 검수자의 CI 대기 시간(합쳐서 15분)과 같은 값이다. 한쪽을 바꾸면 다른 쪽도 바꾼다. 재는 법과 줄이는 순서는 「시간 예산」에 있다.
3. **관문이 아닌 검사는 실패로 끝나지 않는다.** 경고만 내는 검사(정보성 정적 분석, 크기 보고 등)와 주기 검사는 주석, 잡 요약, 이슈로 알리고 성공으로 끝낸다. 검수자는 실패한 검사가 하나라도 있으면 「보류」로 판정하기 때문이다.
4. **검사 명령.** 레포마다 고정 경로의 실행 파일 `scripts/check`를 둔다(「검사 명령」).
5. **기본 브랜치가 깨지면 자동 머지를 멈춘다.** 기본 브랜치의 머지 뒤 검사가 실패 상태이면 자동 진행은 그 레포에서 새 머지를 하지 않는다. 머지 뒤 검사는 관문 밖에 있으므로, 깨진 위에 더 쌓지 않게 하는 장치다. 판정은 「기본 브랜치 검사 상태」에 있다.
6. **테스트를 끄거나 기준을 낮추는 변경은 자동 승인하지 않는다.** 관문을 통과하려고 관문을 약하게 만드는 길을 막는다. 다음 변경은 오너를 기다린다.
   - 테스트를 건너뛰게 하거나 지우는 변경
   - 커버리지·크기·시간 기준값을 낮추는 변경
   - 관문 잡을 `ci-ok`의 `needs`에서 빼는 변경
   - 관문 잡이나 그 단계에 `continue-on-error`를 다는 변경
   - `scripts/check`에서 검사를 빼는 변경
   - 검사를 억누르는 설정을 더하거나 넓히는 변경(`.gitleaksignore`, `.gitleaks.toml`, 인라인 `gitleaks:allow`, `osv-scanner.toml`의 무시 항목)

   워크플로 안의 변경은 보호 경로가 이미 막는다. 워크플로 밖의 변경(테스트 코드, 설정 파일의 기준값, `scripts/check`, 억제 설정)은 파일 이름으로 가릴 수 없으므로, 자동 진행의 검수가 diff를 보고 판단한다.

## 검사 명령

`scripts/check`는 레포 루트에 두는 실행 파일이다. 경로가 고정이라 따로 적어 두지 않는다.

- **담는 것:** 서비스 없이 도는 빠른 검사만 담는다(포맷, 린트, 타입, 단위 테스트, 빌드). DB 통합 테스트, E2E, 이미지 빌드는 담지 않는다. 자동 진행에서는 한 레포의 작업 둘이 오너의 Mac에서 동시에 돌 수 있어서, 서비스를 띄우면 포트와 DB가 부딪친다.
- **만들기:** `${CLAUDE_PLUGIN_ROOT}/templates/ci/check.sh`를 Read로 읽어 Write로 `scripts/check`에 쓰고, `chmod +x scripts/check`를 실행한다(Write는 실행 권한을 남기지 않는다). `# >>> 검사 >>>`와 `# <<< 검사 <<<` 사이에 검사마다 `step <이름> <명령>` 한 줄을 적는다. 레포에 태스크 실행기(melos, pnpm 스크립트, Makefile)가 있으면 그것을 부르는 얇은 래퍼로 둔다. 단계가 하나도 없으면 스스로 실패한다.
- **출력:** 성공하면 마지막 줄이 `scripts/check: <N>단계 통과`이고, 실패하면 `scripts/check: <이름> 실패 (<N>단계 통과 뒤)`를 찍고 종료 코드 1로 끝난다. 결과 검토 전에 돌리고 그 결과를 적는 일은 `waypoint:stage`의 「검토 요약」을 따른다. CI가 있는 레포에서도 돌린다. 빠르고, CI를 한 번 왕복하기 전에 실패를 잡기 때문이다.
- **CI와의 관계:** 관문 워크플로는 같은 검사를 잡의 단계로 직접 적고, `scripts/check`를 부르지 않는다. `scripts/check`는 보호 경로가 아니므로, CI가 이것을 부르면 일반 PR이 이 파일에서 검사를 빼서 관문을 조용히 약하게 만들 수 있다. 관문의 정의는 보호 경로인 워크플로에만 둔다. 두 곳의 내용은 CI 스테이지가 같은 블록 표로 함께 맞춘다.
- **`CLAUDE.md`에 적지 않는 이유:** `CLAUDE.md`는 자동 진행의 보호 경로라서, 그 줄을 더하는 PR은 자동 머지되지 못한다.
- CI가 없는 레포에서는 이 파일 덕분에 검수의 「CI 없음, 테스트 기록 있음」이 무엇을 돌린 결과인지 분명해진다.

## 블록 감지

레포의 신호 파일을 먼저 모은다.

```bash
git ls-files | grep -E '(^|/)(pubspec\.yaml|package\.json|app\.json|app\.config\.[jt]s|go\.mod|Package\.swift|Cargo\.toml|pyproject\.toml|requirements[^/]*\.txt|Dockerfile|openapi\.(ya?ml|json)|[^/]*\.schema\.json|[^/]*\.proto|[^/]*\.xcstrings|[^/]*\.arb)$|\.xcodeproj/project\.pbxproj$|(^|/)src-tauri/|(^|/)(migrations?|db/migrate)/' | head -n 200
```

찾은 파일을 열어 아래 신호와 대조한다.

| 블록 | id | 신호 |
|---|---|---|
| 모바일 앱 | `mobile` | `pubspec.yaml`에 `flutter:` SDK 의존성이 있고 같은 폴더에 `android/`나 `ios/`가 있다. `app.json`·`app.config.*`에 `expo`가 있다. `package.json` 의존성에 `react-native`가 있다. |
| 웹 앱 | `web` | `package.json` 의존성에 `next`, `vite`, `@remix-run/*`, `astro`, `nuxt`, `@sveltejs/kit` 가운데 하나가 있고, 화면을 만드는 폴더(`app/`, `pages/`, `src/routes/`, `src/pages/`)가 있다. |
| 서버·API | `server` | `go.mod`와 `package main`이 있는 서버 진입점, 의존성의 서버 프레임워크(`express`, `@nestjs/core`, `fastify`, `hono`, `koa`, `fastapi`, `flask`, `django`), 배포용 `Dockerfile`, 마이그레이션 폴더(`migrations/`, `db/migrate/`, `prisma/migrations/`, `supabase/migrations/`) |
| 데스크톱 앱 | `desktop` | `Package.swift`의 `.macOS(` 플랫폼과 `executableTarget`, macOS 앱 타깃이 있는 `.xcodeproj`, `src-tauri/` |
| 콘텐츠·데이터 | `content` | 코드가 읽는 콘텐츠 폴더(`content/`, `data/`, 레벨 데이터 등), 번역 카탈로그(`*.xcstrings`, `*.arb`, `locales/`, `i18n/`) |
| API 계약 | `contract` | 같은 레포의 두 블록이 나누는 스키마나 생성물(`openapi.*`, `*.schema.json`, `*.proto`, 공유 타입 패키지) |

- 한 레포에 블록이 여럿일 수 있다(예: 모바일, 서버, 콘텐츠, 계약).
- 콘텐츠 블록은 그 콘텐츠를 읽는 블록이 있을 때만 둔다. 문서(`docs/`)는 콘텐츠가 아니다.
- 어느 블록에도 맞지 않는 코드(CLI, 라이브러리, 스크립트)는 그 언어의 초기 검사(포맷, 린트, 타입, 단위 테스트, 빌드)만 두고 블록 목록에 적지 않는다. 블록이 하나도 없으면 머리 주석에 `블록=없음`을 쓴다.

## 단계 판정

단계는 프로젝트의 사실로 정한다.

| 단계 | 판정 사실 | 신호의 예 |
|---|---|---|
| 초기 | 오너 밖의 누구도 이 레포의 산출물을 쓰지 않는다. | 출시·배포 워크플로가 없거나, 있어도 아직 돈 적이 없다. STATUS에서 출시 스테이지가 시작되지 않았다. |
| 성장 | 오너가 고른 사람(테스터)이 쓰기 시작했다. 일반 사용자는 아직 없다. | 스토어 내부·비공개 테스트 트랙, TestFlight, 스테이징 URL, 사전 출시 태그(`-rc`) |
| 성숙 | 아무나 쓸 수 있거나, 실제 결제·개인정보·타인의 인증 정보를 다룬다. | 스토어 정식 출시, 운영 URL, 정식 릴리스 태그나 Homebrew 배포, 운영 배포 워크플로, 운영에서 켜진 결제 |

- 단계는 레포 단위로 하나다. 같은 CI가 레포 전체에 돌기 때문에, 레포 안의 산출물 가운데 가장 앞선 것을 기준으로 한다.
- 결제나 개인정보를 다루는 코드가 있어도 실제 사용자가 없으면 초기다. 단계는 코드가 아니라 사용 사실로 정한다.
- 신호를 모으는 명령:

  ```bash
  gh release list --limit 20 --json tagName,isPrerelease,isDraft,publishedAt
  git tag -l --sort=-creatordate | head -n 20
  gh run list --limit 200 --json workflowName,conclusion --jq 'group_by(.workflowName) | map({workflow: .[0].workflowName, runs: length, success: map(select(.conclusion == "success")) | length})'
  grep -lE 'environment:[[:space:]]*(name:[[:space:]]*)?(production|prod)' .github/workflows/* 2>/dev/null
  ```

  그리고 STATUS에서 출시·배포 스테이지(Operations)의 상태, 스토어 설정(`eas.json`의 submit 프로필, `fastlane/`의 lane), 문서에 적힌 스테이징·운영 URL을 본다.
- 신호가 엇갈리거나 모자라면 낮은 단계를 제안하고 스테이지 문서의 검토 요약에 가정으로 적는다. 판정 근거는 머리 주석에 한 줄로 남긴다(「결과 기록」). 단계를 바꾸는 변경은 워크플로를 바꾸므로 보호 경로에 걸리고, 오너가 PR을 머지할 때 판정도 함께 확인한다.
- 다시 판정하는 때: CI 구축·보강 스테이지, 자동 진행을 시작할 때, 출시·배포 스테이지가 머지되었을 때.
- **품질 수준과의 관계:** 자동 진행 설정(`docs/waypoint/AUTO.md`)의 「품질: 테스트 수준」(기본·높음·최상)은 단계를 바꾸지 않고, 같은 단계 안의 기준값만 조절한다(`blocks.md`의 「품질 수준」). AUTO.md가 없으면 기본을 쓴다. `맡김`이면 기본을 쓰고 `[자동·맡김]` 결정으로 남긴다.

## 조합 절차

1. 「블록 감지」와 「단계 판정」으로 블록 목록과 단계를 정한다.
2. 템플릿을 Read로 읽어 Write로 복사한다.

   | 템플릿 | 복사할 곳 | 둘 때 |
   |---|---|---|
   | `${CLAUDE_PLUGIN_ROOT}/templates/ci/check.sh` | `scripts/check`(이어서 `chmod +x scripts/check`) | 늘 |
   | `${CLAUDE_PLUGIN_ROOT}/templates/ci/pr.yml` | 관문 워크플로. 새로 만들면 `.github/workflows/ci.yml`, 이미 있으면 그 파일을 이 뼈대에 맞춘다 | 늘 |
   | `${CLAUDE_PLUGIN_ROOT}/templates/ci/periodic.yml` | `.github/workflows/periodic.yml` | 성장 단계부터 |
   | `${CLAUDE_PLUGIN_ROOT}/templates/ci/release-guard.yml` | `.github/workflows/release-guard.yml` | 출시·운영 배포 워크플로가 있을 때 |

3. 관문 워크플로를 채운다.
   - 첫 줄의 머리 주석을 「결과 기록」대로 채운다. 첫 줄이 `# waypoint-ci:`인 워크플로는 레포에 하나만 둔다.
   - `push.branches`의 `<기본 브랜치>`를 레포의 기본 브랜치 이름으로 바꾼다(`on:`에는 표현식을 쓸 수 없다). 초기 단계이면서 출시 워크플로가 없으면 `push` 트리거를 지운다. 출시 확인이 태그 커밋의 `ci-ok`를 이 `push` 실행에서 찾기 때문이다.
   - `changes` 잡에 블록마다 `emit <블록 id> '<경로 정규식>'` 줄과 `outputs` 줄을 더한다. 정규식에는 블록의 소스 폴더뿐 아니라 그 블록의 매니페스트·잠금 파일·루트 도구 설정(예: 루트 `pubspec.lock`, `melos.yaml`, `analysis_options.yaml`, `package.json`, `tsconfig.json`), 블록이 읽는 콘텐츠 경로와 계약 파일도 넣는다. 좁게 잡으면 그 파일만 바꾼 PR(예: Dependabot 잠금 파일 PR)에서 블록 검사가 건너뛰어진 채 `ci-ok`가 통과하므로, 확실하지 않으면 넓게 잡는다.
   - 자리 표시 `block` 잡을 지우고, `blocks.md`에서 지금 단계까지의 행대로 블록 잡을 만든다. 잡 id는 블록 id로 시작하고(예: `mobile-test`), `needs: changes`와 `if: needs.changes.outputs.<블록 id> != 'false'`를 단다. `outputs` 줄을 빠뜨리거나 이름을 틀리면 출력이 빈 문자열이 되는데, 이 조건은 그때 건너뛰지 않고 돈다. 검사는 단계로 직접 적는다. 모든 잡에 `timeout-minutes`를 두고, 의존성 캐시는 setup 액션의 cache 옵션을 켠다.
   - 초기 단계이면 `secrets`와 `deps-vuln` 잡을 지운다. 비공개 레포는 초기에도 `secrets`를 남겨도 된다. 초기의 의존성 취약점은 Dependabot 알림으로 대신하고, 켜는 일은 레포 설정이라 STATUS 「오너 할 일」에 올린다.
   - `ci-ok`의 `needs`를 남은 모든 잡 id로 맞춘다.
   - 성숙 단계에서는 서드파티 액션을 커밋 SHA로 고정한다(`uses: <액션>@<40자 SHA> # <버전>`). 템플릿의 `actions/checkout`은 이미 고정되어 있다.
4. 레포 고유 검사(표준에 없는 그 레포만의 검사)는 지우거나 기준을 낮추지 않고 블록 잡이나 별도 잡으로 옮겨 `ci-ok`의 `needs`에 넣는다. 레포가 이미 표준보다 엄격한 기준을 쓰면 그대로 둔다.
5. `blocks.md`의 「검사를 어디에 둘지」대로 무거운 검사를 머지 뒤(잡에 `if: github.event_name == 'push'`), 야간(`periodic.yml`의 `nightly`), 출시로 보낸다. 관문에서 옮긴 검사는 관문이 아니게 된다는 사실을 워크플로 주석과 스테이지 문서에 적는다.
6. 남은 자리 표시를 찾는다: `grep -nF -e '<기본 브랜치>' -e '<목록>' -e '<블록 id>' -e '자리 표시' .github/workflows/*.yml`. `pr.yml`의 `block` 잡은 채우지 않으면 실패한다. `periodic.yml`의 `nightly`는 켠 뒤 `suite` 단계를 채우지 않으면 매번 이슈가 생긴다. 쓰지 않으면 `if: ${{ false }}`인 채로 둔다.
7. 워크플로를 검사한다. actionlint가 있으면 `actionlint .github/workflows/*.yml`을 돌린다. `outputs`에 없는 출력 이름을 잡는다. 남은 지적이 의도한 것(꺼 둔 `nightly`의 `if: ${{ false }}`)뿐이어야 한다. `scripts/check`를 로컬에서 돌리고, 워크플로 PR에서는 `gh pr checks <번호>`로 `ci-ok`가 실제로 통과하는지 본 뒤 「시간 예산」을 잰다.

## PR 두 개

CI 구축은 PR 두 개로 나눈다. CI 보강과 단계 올리기에서 `scripts/check`를 고치지 않으면 첫 PR은 없다.

- 첫 PR은 `scripts/check`만 만든다. 이 PR은 보호 경로(`.github/workflows/**`, `CLAUDE.md` 등)를 건드리지 않으므로, 자동 진행의 관문을 통과하면 자동 머지된다. 이 PR이 머지되면 그 뒤의 모든 결과 검토가 같은 명령으로 테스트 기록을 남긴다.
- 둘째 PR은 워크플로를 만들거나 바꾼다. `.github/workflows/**`가 보호 경로이므로 늘 오너를 기다린다. 오너가 머지할 때 단계 판정(머리 주석)도 함께 확인한다. 레포의 `CLAUDE.md`에 `scripts/check`를 안내하고 싶으면 그 수정도 이 PR에 싣는다.
- 둘째 PR이 기다리는 동안에도 자동 진행은 다른 스테이지를 이어 간다. 그 레포의 결과 검토는 「CI 없음, 테스트 기록 있음」으로 계속 자동 머지될 수 있다.

## 시간 예산

`<관문>`에 관문 워크플로의 파일 이름을 넣는다.

```bash
gh run list --workflow <관문> --event pull_request --status completed --limit 10 --json startedAt,updatedAt \
  --jq '[.[] | ((.updatedAt | fromdateiso8601) - (.startedAt | fromdateiso8601))] | sort | {n: length, median: (if length == 0 then null elif length % 2 == 1 then .[length/2|floor] else (.[length/2-1] + .[length/2]) / 2 end), max: max}'
```

- 출력의 `median`과 `max`는 초다. `median`이 600 이하이고 `max`가 900 이하이면 약속 2를 지킨다. 실행이 10회보다 적으면 있는 만큼 본다.
- 실행 시간은 실행 단위로 잰다. `ci-ok`가 마지막 잡이므로 「`ci-ok`가 끝날 때까지」와 거의 같다.
- 넘으면 이 순서로 줄인다: 의존성 캐시 → 잡을 나눠 병렬로 → 샤드 → 머지 뒤나 야간으로 옮기기. 옮긴 검사는 관문이 아니게 된다는 사실을 워크플로 주석과 스테이지 문서에 적는다.

## 기본 브랜치 검사 상태

「약속」 5의 판정이다. 기본 브랜치의 머지 뒤 검사가 실패 상태인지 본다.

1. 관문 워크플로를 찾는다. `.github/workflows/`에서 첫 줄이 머리 주석인 파일이다. 없으면 판정하지 않는다(멈추지 않는다).

   ```bash
   for f in .github/workflows/*.yml .github/workflows/*.yaml; do [ -f "$f" ] && head -n 1 "$f" | grep -q '^# waypoint-ci:' && basename "$f"; done
   ```

2. 관문 워크플로의 기본 브랜치 `push` 실행 가운데 끝난 가장 최근 것을 본다.

   ```bash
   gh run list --workflow <관문> --branch <기본 브랜치> --event push --status completed --limit 1 --json conclusion,headSha,url
   ```

3. `conclusion`이 `success`가 아니면 그 레포의 자동 머지를 멈추고, 실행 URL과 함께 「기본 브랜치 검사 실패」를 오너에게 올린다. 결과가 없으면(아직 `push` 실행이 없음) 멈추지 않는다. 고치는 PR이 머지되어 다음 `push` 실행이 통과하면 풀린다.

- 이 판정은 관문 워크플로의 `push` 실행만 본다. `schedule`·`workflow_dispatch` 실행과 주기 검사 워크플로(`periodic.yml`)는 보지 않는다. 주간 취약점 스캔과 야간 스위트의 실패는 이슈로만 다룬다. 이 PR과 상관없는 취약점 공개가 모든 머지를 막지 않게 하려는 것이다(`blocks.md` 공통 블록의 의존성 취약점 줄). 그래서 커밋의 check-runs를 통째로 보지 않는다. 주기 실행의 결과도 같은 커밋에 붙기 때문이다.
- `periodic.yml`은 발견하거나 실패해도 워크플로를 성공으로 끝내므로, 주기 실행이 기본 브랜치 커밋에 실패 표시를 남기지 않는다.
- 자동 진행이 이 판정을 어디에서 쓰는지는 자동 진행 쪽 규칙이 정한다.

## 배포 트리거

- **운영 배포는 기본 브랜치 push로 시작하지 않는다.** 출시 태그나 `workflow_dispatch`(수동 실행)로만 시작한다.
- **태그 출시는 관문을 다시 확인한다.** 출시·운영 배포 워크플로의 첫 잡으로 `release-guard.yml`을 부른다(부르는 법은 그 파일의 머리 주석). 이 잡은 출시할 커밋이 기본 브랜치에 있고 그 커밋의 `ci-ok`가 통과했는지 확인한다. 그래서 관문 워크플로에 기본 브랜치 `push` 트리거가 있어야 한다.
- **스테이징·미리보기 배포는 머지에 붙여도 된다.** 다만 운영 데이터와 운영 비밀을 쓰지 않아야 스테이징으로 본다.
- **「머지가 곧 배포인 레포」는 운영 배포만 본다.** 운영 배포란 production 환경(GitHub Environment 이름, 운영 도메인), 스토어 정식 트랙, 정식 릴리스 공개를 뜻한다. 스테이징 배포만 머지에 붙은 레포는 그런 레포가 아니다.
- 운영 배포 자체는 늘 오너를 기다린다.

## 결과 기록

- **머리 주석:** 관문 워크플로의 첫 줄에 `# waypoint-ci: 블록=<목록> 단계=<초기|성장|성숙> 판정=<YYYY-MM-DD> 근거=<한 줄>`을 둔다.
  - `블록=`에는 블록 id를 공백 없이 쉼표로 잇는다. 블록이 없으면 `없음`을 쓴다.
  - 예: `# waypoint-ci: 블록=mobile,server,content,contract 단계=성장 판정=2026-12-01 근거=TestFlight 내부 배포와 스테이징 서버`
  - 워크플로 파일은 보호 경로라서 이 줄은 오너가 머지할 때만 바뀐다. 그래서 별도 파일을 두지 않는다.
- **스테이지 문서:** 감지한 블록과 신호, 단계 판정의 근거, 지운 템플릿 잡과 그 이유, 관문에서 옮긴 검사, 잰 시간 예산을 적는다.
