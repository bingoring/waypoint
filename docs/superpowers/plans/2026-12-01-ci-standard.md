# 프로젝트 성격별 CI 표준 — 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 승인된 CI 표준을 플러그인에 넣는다. 새 스킬 `waypoint:ci`(본문, 블록 표, 출처)와 CI 템플릿 네 개를 만들고, stage 스킬의 `테스트:` 줄에 검사 명령 문장을 더한다.

**Architecture:** 규칙과 절차는 `plugin/skills/ci/SKILL.md`에, 블록별 검사 표는 같은 폴더의 `blocks.md`에, 출처와 조회일은 `sources.md`에 둔다. 템플릿(`plugin/templates/ci/`)은 정확해야 하는 공통 뼈대만 담고, 블록 잡은 레포마다 채운다. 템플릿은 이 레포에서 실행할 수 없으므로, 각 `run` 스크립트를 YAML에서 꺼내 가짜 `gh`·`docker`와 임시 git 레포로 직접 돌리는 테스트를 둔다.

**Tech Stack:** Claude Code 플러그인(스킬, 템플릿), GitHub Actions YAML, POSIX sh, jq, python3 + PyYAML(테스트)

**Spec:** `docs/superpowers/specs/2026-12-01-ci-standard-design.md`(이하 「설계」), 조사 부록 `docs/superpowers/specs/2026-12-01-ci-standard-research.md`

## 오너가 정할 것 (계획 승인 때 함께)

1. **멈춤 판정의 범위(맡겨진 모호한 점).** 설계 5.3절 5의 「기본 브랜치 최신 커밋의 머지 뒤 검사 실패」를 **관문 워크플로의 `push` 실행**으로 한정한다. 주간 취약점 스캔과 야간 스위트(`periodic.yml`)는 발견하거나 실패해도 워크플로를 성공으로 끝내고 이슈로만 알린다. 두 겹으로 막는다: 멈춤 판정은 `schedule` 실행을 보지 않고, 주기 실행은 커밋에 빨간 표시를 남기지 않는다. 설계 5.3절 3(관문이 아닌 검사는 실패로 끝나지 않는다)과도 맞는다.
2. **초기 단계의 `push` 트리거(두 번째 모호한 점).** `pull_request` 실행의 검사는 PR head 커밋에 붙고, 머지는 기본 브랜치에 새 커밋을 만든다. 그래서 출시 확인(설계 5.7절)이 태그 커밋에서 `ci-ok`를 찾으려면 관문 워크플로가 기본 브랜치 `push`에서도 돌아야 한다. 그런데 설계 5.4절은 초기의 머지 뒤 검사를 「없음」으로 둔다. **추천:** `pr.yml`에 `push` 트리거를 두고, 「초기이면서 출시 워크플로가 없는 레포」에서만 지운다.
3. **템플릿 범위.** 설계 5.8절은 템플릿을 집계 잡, 변경 감지, rebase 확인, 출시 확인으로 한정했다. 이 계획은 공통 블록의 성장 단계 검사 두 개(gitleaks 비밀 스캔 `secrets`, 새로 들어온 취약점만 막는 `deps-vuln`)도 `pr.yml`에 넣는다. 블록과 상관없는 공통 검사이고, 「새로 들어온 것만」 비교는 레포마다 새로 쓰면 틀리기 쉽기 때문이다. 초기 단계에서는 두 잡을 지운다.
4. **README.** 스킬 표에 `waypoint:ci` 한 줄을 더하고 트리 주석의 스킬 수를 고친다. 설계 5.8절 목록 밖이고, PR #8도 같은 표를 고치므로 나중에 머지하는 쪽이 rebase로 맞춘다. **추천:** 이 PR에 넣는다.
5. **actionlint 일회 검사.** 테스트는 스크립트 동작과 YAML 구조를 보지만, GitHub 표현식 문법은 보지 못한다. `brew install actionlint`(다운로드)로 템플릿 네 개를 한 번 검사할지 정한다. **추천:** 한다. 테스트 스위트에는 넣지 않는다.
6. **실행 방식.** 아래 「실행 방식」을 본다.

## Global Constraints

- **작업 위치:** waypoint의 worktree `.claude/worktrees/ci`, 브랜치 `feat/ci`(`origin/master`에서 시작). 메인 체크아웃은 master에 두고 이 계획 문서만 거기서 커밋한다.
- **PR로 올린다.** 오너가 머지한다. 커밋은 conventional commit 한 줄이고, 커밋 메시지와 PR 본문에 공동작업 트레일러나 AI 서명을 넣지 않는다. 커밋 직후 push한다.
- **손대지 않는 것:** `plugin/core-rules.md`, `stage`를 뺀 기존 스킬, `plugin/templates/inspector-brief-template.md`, 설계 문서, `FRAMEWORK.md`, `_templates/`. 자동 진행 쪽 수정(설계 5.10절)은 PR #8과 겹치므로 범위 밖이다.
- **PR #8과 겹치지 않게:** `tests/plugin-files.test.sh`의 `SKILLS=` 줄(8행)과 파일 끝(`inspection-final-fixes` 블록 뒤)을 고치지 않는다. 새 검사 블록은 `inspection-evidence` 블록과 `inspector-brief` 블록 사이에 넣는다. stage 스킬의 `테스트:` 줄은 PR #8이 바로 아래에 줄을 더하므로 충돌을 피할 수 없다. PR 본문에 적는다.
- **기존 테스트에 걸리는 것:** `framework-split`은 `plugin/skills/*/SKILL.md`를 모두 대상으로 삼으므로, `ci/SKILL.md`의 줄이 `FRAMEWORK.md`의 줄을 포함하면 실패한다. `xref`는 `` `waypoint:X`의 「Y」 `` 형식을 검사하므로, master에 없는 `waypoint:auto`는 이 형식으로 가리키지 않는다. `templates-no-old-ref`는 템플릿 안의 `_templates`·`FRAMEWORK`를 막는다.
- **템플릿 안에서는 경로 대신 스킬 이름(`waypoint:ci`)을 쓴다.** 스킬 본문은 템플릿을 `${CLAUDE_PLUGIN_ROOT}/templates/ci/<파일>`로, 참조 문서를 `${CLAUDE_PLUGIN_ROOT}/skills/ci/<파일>`로 가리킨다.
- **한 규칙은 한 곳에:**

  | 규칙 | 둘 곳 | 가리키는 곳 |
  |---|---|---|
  | 약속 6개, 검사 명령, 블록 감지, 단계 판정, 조합 절차, PR 두 개, 시간 예산, 기본 브랜치 검사 상태, 배포 트리거, 결과 기록 | `ci/SKILL.md` | 템플릿 머리 주석(스킬 이름만) |
  | 공통·구성 요소 블록 표, 품질 수준 표, 검사를 어디에 둘지 | `ci/blocks.md` | `ci/SKILL.md` |
  | 출처, 조회일, 확인 수준, 도구 버전, 미확인 사항 | `ci/sources.md` | `ci/blocks.md`의 근거 id |
  | 결과 검토 전에 `scripts/check`를 돌리고 `테스트:` 줄에 적기 | `stage/SKILL.md` 「검토 요약」 | `ci/SKILL.md` 「검사 명령」 |

- **설계에서 그대로 옮길 값:** 집계 잡 id와 이름 `ci-ok`, 시간 목표 「최근 10회 중앙값 10분 이하」, 상한 「15분」(검수자 대기와 같은 값), 검사 명령 경로 `scripts/check`, 머리 주석 `# waypoint-ci: 블록=<목록> 단계=<초기|성장|성숙> 판정=<YYYY-MM-DD> 근거=<한 줄>`, 커버리지 변경분 70%·80%, 비공개 레포 포함 금액 $12(Linux 2코어 약 2,000분), 플래키 재시도 1회.
- **이 계획이 정하는 이름:**
  - 블록 id: `mobile`, `web`, `server`, `desktop`, `content`, `contract`. 머리 주석의 `블록=`과 변경 감지 출력 이름에 같이 쓴다. 공통 블록만 있으면 `블록=없음`.
  - 채운 머리 주석의 정규식: `^# waypoint-ci: 블록=(없음|[a-z]+(,[a-z]+)*) 단계=(초기|성장|성숙) 판정=[0-9]{4}-[0-9]{2}-[0-9]{2} 근거=.+$`
  - 관문 워크플로: 첫 줄이 `# waypoint-ci:`인 워크플로 파일. 레포에 하나만 둔다. 새로 만들면 `.github/workflows/ci.yml`, 이미 있으면 그 이름을 유지한다. `name: ci`.
  - `pr.yml`의 잡: `changes`, `rebase`, `secrets`, `deps-vuln`, `block`(자리 표시), `ci-ok`. 변경 감지 출력: `deps`와 블록 id마다 하나.
  - `periodic.yml`: `name: periodic`, 잡 `vuln-scan`, `nightly`, `report`. 이슈 제목 `[waypoint-ci] 주기 검사: 취약점 스캔`, `[waypoint-ci] 주기 검사: 야간 스위트`.
  - `release-guard.yml`: `on: workflow_call`, 잡 `guard`.
  - `scripts/check` 출력: 단계마다 `==> <이름>`, 성공하면 마지막 줄 `scripts/check: <N>단계 통과`, 실패하면 `scripts/check: <이름> 실패 (<N>단계 통과 뒤)`와 종료 코드 1, 단계가 없으면 `scripts/check: 검사가 하나도 없다`와 종료 코드 1.
- **도구 버전(조회일 2026-12-01, `gh api repos/<레포>/releases/latest`, 공식 확인):** `actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1`(태그의 커밋 SHA 확인함), `ghcr.io/google/osv-scanner:v2.7.1`, `zricethezav/gitleaks:v8.30.1`. 액션은 처음부터 SHA로 고정한다. `sources.md`에 같은 값을 적는다.
- **테스트 의존성:** `python3`와 PyYAML(없으면 `FAIL ci-yaml: PyYAML 없음(pip3 install pyyaml)`으로 실패하고 건너뛰지 않는다), `jq`, `git`. PyYAML은 `on:` 키를 `True`로 읽으므로 `doc.get("on", doc.get(True))`로 꺼낸다.

## Review Focus

테스트가 문자열만 보면 지나칠 경우들이다. 각각 아래 Task의 동작 테스트가 맡는다.

1. **앞 잡이 실패해 뒤 잡이 건너뛰어진 PR.** `changes`가 실패하면 블록 잡은 `skipped`가 된다. 기대 동작: `ci-ok`가 실패한다. Task 2의 `ci-ok` 단언 테스트(`changes=failure`, `block=skipped` → 실패)와 「`needs`에 모든 잡」 구조 테스트가 맡는다.
2. **채우지 않은 템플릿이 그대로 통과하는 경우.** 기대 동작: 자리 표시 잡 `block`과 단계가 없는 `scripts/check`가 실패한다. Task 1·2가 맡는다.
3. **주기 스캔이 취약점을 찾거나 도구가 실패한 주.** 기대 동작: 스캔 잡은 성공으로 끝나고 이슈가 생기며, 멈춤 판정은 이 실행을 보지 않는다. Task 3의 `vuln-scan` 동작 테스트와 Task 4의 멈춤 판정 명령(`--event push`) 검사가 맡는다.
4. **같은 실패가 매주 이슈를 새로 만드는 경우.** 기대 동작: 같은 제목의 열린 이슈가 있으면 댓글만 단다. Task 3의 `report` 동작 테스트가 맡는다.
5. **태그 커밋의 `ci-ok`가 재실행으로 여러 개이거나 하나도 없는 경우.** 기대 동작: 가장 늦게 끝난 것이 `success`일 때만 통과하고, 없으면 `push` 트리거를 안내하며 실패한다. Task 3의 `guard` 동작 테스트가 맡는다.

---

## 파일 구조

| 파일 | 할 일 | Task |
|---|---|---|
| `plugin/templates/ci/check.sh` | `scripts/check` 뼈대 | 1 |
| `plugin/templates/ci/pr.yml` | PR 관문 뼈대 | 2 |
| `plugin/templates/ci/periodic.yml` | 주기 검사 뼈대 | 3 |
| `plugin/templates/ci/release-guard.yml` | 출시 확인(재사용 워크플로) | 3 |
| `plugin/skills/ci/SKILL.md` | 새 스킬 `waypoint:ci` | 4 |
| `plugin/skills/ci/blocks.md` | 블록 표(참조) | 4 |
| `plugin/skills/ci/sources.md` | 출처(참조) | 4 |
| `plugin/skills/stage/SKILL.md` | `테스트:` 줄에 한 문장 | 4 |
| `README.md` | 스킬 표 한 줄, 스킬 수 | 4 |
| `tests/ci-templates.test.sh` (새) | 템플릿 `run` 스크립트의 동작과 YAML 구조 | 1~3 |
| `tests/plugin-files.test.sh` | 파일, 머리 주석, 문자열, 스킬 문장 검사 | 2~4 |

`tests/ci-templates.test.sh`는 다른 테스트처럼 `fail <이름> <내용>`을 쓰고 마지막에 `all passed`를 찍는다. YAML에서 `run`을 꺼내는 도우미 `run_of <파일> <잡> <단계 name>`(python3+PyYAML)과, 호출을 기록하고 정해 둔 출력을 내는 가짜 `gh`·`docker`(임시 폴더에 만들어 `PATH` 앞에 둔다)를 파일 앞부분에 둔다. 꺼낸 스크립트는 GitHub 기본 셸과 같은 `bash -e`로 돌린다.

---

### Task 1: 작업 위치와 `check.sh`

**Files:**
- Create: `plugin/templates/ci/check.sh`, `tests/ci-templates.test.sh`

**Interfaces:**
- Produces: `step <이름> <명령...>` 함수, 검사 자리를 감싸는 표시 줄 `# >>> 검사 >>>`와 `# <<< 검사 <<<`, 출력 형식(Global Constraints). Task 4의 스킬이 이 이름들을 안내한다.

- [ ] **Step 1: worktree를 만든다**

```bash
git -C /Users/ywyeom/private/waypoint pull --rebase
git -C /Users/ywyeom/private/waypoint worktree add .claude/worktrees/ci -b feat/ci origin/master
```

- [ ] **Step 2: 실패하는 테스트를 쓴다** (`tests/ci-templates.test.sh`, 검사 이름 `check-sh`)

임시 레포 `$T/r`에 템플릿을 `scripts/check`로 복사하고, 표시 줄 사이를 바꿔 `sh $T/r/scripts/check`를 `/`에서 실행한다.
- 첫 줄이 `#!/bin/sh`이고 `set -eu` 줄이 있다.
- 그대로 실행하면 종료 코드 1, 출력에 `scripts/check: 검사가 하나도 없다`.
- `step 하나 true` / `step 둘 true` → 종료 코드 0, `==> 하나`가 있고 마지막 줄이 `scripts/check: 2단계 통과`.
- `step 하나 true` / `step 둘 false` / `step 셋 true` → 종료 코드 1, `scripts/check: 둘 실패 (1단계 통과 뒤)`가 있고 `==> 셋`이 없다.
- `step 위치 test -f marker`(레포 루트에 `marker`) → 종료 코드 0. 다른 폴더에서 불러도 레포 루트에서 돈다.

- [ ] **Step 3: 테스트가 실패하는지 본다**

Run: `sh tests/ci-templates.test.sh`
Expected: `FAIL check-sh: ... 없음`

- [ ] **Step 4: `plugin/templates/ci/check.sh`를 쓴다**

머리 주석 세 줄: 서비스 없이 도는 빠른 검사(포맷, 린트, 타입, 단위 테스트, 빌드)만 담는다, DB 통합 테스트·E2E·이미지 빌드는 넣지 않는다, CI는 이 파일을 부르지 않고 관문은 워크플로에 있다(`waypoint:ci`). `cd "$(dirname "$0")/.."`로 레포 루트에 간다. `step`은 `if "$@"; then` 안에서 명령을 돌려 실패를 잡는다. 표시 줄 사이에는 블록별 주석 예시(`dart format --output=none --set-exit-if-changed .`, `flutter analyze`, `npx tsc --noEmit`, `go vet ./...`, `swift build -Xswiftc -warnings-as-errors`)만 두고, 그 뒤에 「단계가 0이면 실패」 줄을 둔다.

- [ ] **Step 5: 테스트가 통과하는지 본다**

Run: `sh tests/ci-templates.test.sh`
Expected: `all passed`

- [ ] **Step 6: 커밋**

```bash
git add plugin/templates/ci/check.sh tests/ci-templates.test.sh
git commit -m "feat(plugin): CI 검사 명령 템플릿" && git push -u origin feat/ci
```

---

### Task 2: `pr.yml`

**Files:**
- Create: `plugin/templates/ci/pr.yml`
- Modify: `tests/ci-templates.test.sh`, `tests/plugin-files.test.sh`(`inspection-evidence` 블록 뒤)

**Interfaces:**
- Consumes: 블록 id, 머리 주석 형식(Global Constraints)
- Produces: 잡 id와 `changes` 출력 이름, `emit <블록 id> <경로 정규식(ERE)>` 줄 형식, 자리 표시 `<기본 브랜치>`. Task 4의 스킬이 채우는 법을 안내한다.

- [ ] **Step 1: osv-scanner의 동작을 확인한다**

로컬 `osv-scanner` 2.7.0으로, 알려진 취약 버전 하나를 담은 가짜 `package-lock.json`(사용자 데이터 없이 새로 만든 폴더)을 `scan source -r --format json`으로 스캔한다. 취약점이 있을 때·없을 때·패키지가 없을 때의 종료 코드와 취약점 id의 JSON 경로(`.results[].packages[].vulnerabilities[].id`로 예상)를 기록한다. 예상과 다르면 Step 4의 비교 스크립트를 실측대로 쓰고, 결과를 Task 4의 `sources.md`에 적는다.

- [ ] **Step 2: 실패하는 테스트를 쓴다**

`tests/ci-templates.test.sh`(검사 이름 `ci-pr-*`):
- **구조:** 최상단 `permissions == {"contents": "read"}`, 잡 단위 `permissions` 없음. 트리거는 `pull_request`와 `push`뿐이고, `pull_request`에 `paths`·`paths-ignore`·`branches`가 없으며, `push.branches == ["<기본 브랜치>"]`. `concurrency`에 `cancel-in-progress`가 있다. 모든 잡에 `timeout-minutes`가 있다. `ci-ok`는 `name: ci-ok`, `if: always()`이고, `needs`의 집합이 `ci-ok`를 뺀 모든 잡 id와 같다. `block`에는 `if`가 없다.
- **`ci-ok` 단언:** `NEEDS`에 JSON을 넣어 돌린다. `{"a":{"result":"success"},"b":{"result":"skipped"}}` → 0. `failure`, `cancelled`, 알 수 없는 값이 하나라도 있으면 → 1이고 출력에 그 잡 이름이 있다. `{}` → 1.
- **`changes`:** 임시 레포에 base 커밋, PR 커밋, 「`HEAD^1`=base, `HEAD^2`=PR」인 머지 커밋을 만들고 `EVENT=pull_request`, `GITHUB_OUTPUT=<파일>`로 돌린다. PR이 `pubspec.lock`을 바꾸면 `deps=true`, `README.md`만 바꾸면 `deps=false`, `.github/workflows/x.yml`을 바꾸면 `deps=true`(전부 돎), `EVENT=push`이면 `deps=true`, 머지 커밋이 아니면(`HEAD^2` 없음) 종료 코드 1.
- **`rebase`:** `refs/remotes/origin/master`를 둔 임시 레포에서 `BASE_REF=master`로 돌린다. PR 쪽에 base를 머지한 커밋이 있으면 1, 선형이면 0.
- **`deps-vuln`:** 가짜 `docker`가 마운트 경로(base는 `$RUNNER_TEMP/base`)에 따라 정해 둔 JSON과 종료 코드를 낸다. base `{X}`, head `{X, Y}` → 1이고 출력에 `Y`. head `{X}` → 0. head 종료 코드 128(패키지 없음) → 빈 결과로 보고 0. 종료 코드 127 → 1.

`tests/plugin-files.test.sh`(검사 이름 `ci-pr`): 파일이 있다. 첫 줄이 머리 주석 형식과 글자 그대로 같다. `pull_request_target`, `workflow_run`이 없다. `actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1`이 있고 `actions/checkout@v`는 없다.

- [ ] **Step 3: 테스트가 실패하는지 본다**

Run: `sh tests/ci-templates.test.sh; sh tests/plugin-files.test.sh`
Expected: `FAIL ci-pr...`

- [ ] **Step 4: `plugin/templates/ci/pr.yml`을 쓴다**

- **머리 주석:** 첫 줄은 머리 주석 형식 그대로. 이어서 「PR 관문 워크플로. `waypoint:ci`의 약속을 지킨다」, 워크플로 단위 `paths:`를 쓰지 않는다, 관문 잡은 모두 `ci-ok`의 `needs`에 넣는다, `scripts/check`를 부르지 않는다는 주석.
- **트리거:** `pull_request:`(필터 없음), `push: branches: ['<기본 브랜치>']`(초기이면서 출시 워크플로가 없으면 지운다는 주석). `concurrency`는 `group: ci-${{ github.event.pull_request.number || github.sha }}`, `cancel-in-progress: ${{ github.event_name == 'pull_request' }}`.
- **`changes`**(5분): 체크아웃 `fetch-depth: 0`. PR이면 `HEAD^2`가 있는지 확인하고 `git diff --name-only HEAD^1 HEAD`를 바뀐 파일로 쓴다. `push`이거나 `.github/`가 바뀌었으면 모든 출력을 `true`로 낸다. `emit deps '(^|/)(package-lock\.json|pnpm-lock\.yaml|yarn\.lock|pubspec\.lock|go\.sum|Cargo\.lock|poetry\.lock|uv\.lock|requirements[^/]*\.txt|Package\.resolved|Gemfile\.lock)$'` 한 줄과 블록 id 예시 주석(`# emit mobile '^(app/|packages/|content/)'`). 입력은 `env:`로만 받는다(`EVENT: ${{ github.event_name }}`).
- **`rebase`**(5분, `if: github.event_name == 'pull_request'`): tokens-are-running-out `ci.yml`의 「No merge commits from the base」 단계와 같은 방식. `HEAD^2`와 `refs/remotes/origin/$BASE_REF`를 확인하고 `git log --merges "refs/remotes/origin/$BASE_REF..HEAD^2"`가 비어 있지 않으면 실패한다.
- **`secrets`**(10분, 성장부터라는 주석): `fetch-depth: 0`, `docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:v8.30.1 git /repo --redact --verbose --exit-code 1`.
- **`deps-vuln`**(15분, 성장부터, `if: github.event_name == 'pull_request' && needs.changes.outputs.deps == 'true'`): `git worktree add "$RUNNER_TEMP/base" HEAD^1`로 base를 꺼내 base와 head를 각각 스캔한다. 결과 파일은 `$RUNNER_TEMP`에 쓴다. `"<패키지> <취약점 id>"` 목록을 만들어 `comm -13`으로 head에만 있는 줄을 찾고, 있으면 그 줄들을 출력하고 실패한다. 종료 코드 해석은 Step 1의 실측을 따른다.
- **`block`**(15분, `needs: changes`): 자리 표시. 블록마다 잡을 두고 `if: needs.changes.outputs.<블록 id> == 'true'`를 단다는 주석, 의존성 캐시는 setup 액션의 cache 옵션을 켠다는 주석. 단계는 `::error::`로 「채우지 않은 자리 표시」를 알리고 `exit 1`.
- **`ci-ok`**(5분, `if: always()`, `needs: [changes, rebase, secrets, deps-vuln, block]`): `NEEDS: ${{ toJSON(needs) }}`를 받아 jq로 각 잡의 결과를 한 줄씩 찍고, `success`·`skipped`가 아닌 잡이 있거나 잡이 하나도 없으면 실패한다. 판정은 `if:` 표현식이 아니라 `run` 안에서 한다.

- [ ] **Step 5: 테스트가 통과하는지 본다**

Run: `for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done`
Expected: 모든 파일이 `all passed`, `FAILED` 줄 없음

- [ ] **Step 6: 커밋**

```bash
git add plugin/templates/ci/pr.yml tests/ci-templates.test.sh tests/plugin-files.test.sh
git commit -m "feat(plugin): CI PR 관문 템플릿" && git push
```

---

### Task 3: `periodic.yml`과 `release-guard.yml`

**Files:**
- Create: `plugin/templates/ci/periodic.yml`, `plugin/templates/ci/release-guard.yml`
- Modify: `tests/ci-templates.test.sh`, `tests/plugin-files.test.sh`

**Interfaces:**
- Consumes: `ci-ok` 이름(Task 2), 이슈 제목(Global Constraints)
- Produces: `vuln-scan`의 출력 `result`(`ok`·`found`·`error`), 출시 워크플로에서 부르는 법(`uses: ./.github/workflows/release-guard.yml`, 호출 잡에 `permissions: {contents: read, checks: read}`)

- [ ] **Step 1: 실패하는 테스트를 쓴다**

`tests/ci-templates.test.sh`:
- **`ci-periodic` 구조:** 최상단 `permissions == {"contents": "read"}`. 트리거는 `schedule`과 `workflow_dispatch`뿐이다. 잡 단위 `permissions`는 `report`에만 있고 `{"contents": "read", "issues": "write"}`이다. 모든 잡에 `timeout-minutes`가 있다. `report`는 `if: always()`이고 `needs`가 `vuln-scan`, `nightly`를 담는다.
- **`vuln-scan` 동작:** 가짜 `docker`의 종료 코드 0 → 종료 코드 0, `result=ok`. 1 → 0, `result=found`. 127 → 0, `result=error`. 어느 경우에도 스크립트는 실패로 끝나지 않는다.
- **`report` 동작(가짜 `gh`):** `SCAN_JOB=success`, `SCAN_RESULT=found`이고 열린 이슈가 없으면 `gh issue create`가 제목 `[waypoint-ci] 주기 검사: 취약점 스캔`으로 한 번 불린다. 같은 제목의 열린 이슈 #7이 있으면 `gh issue comment 7`만 불린다. `SCAN_RESULT=ok`, `NIGHTLY_JOB=skipped`이면 `gh`가 불리지 않는다. `SCAN_JOB=failure`(출력 없음)이면 이슈가 생긴다. `NIGHTLY_JOB=failure`이면 제목 `[waypoint-ci] 주기 검사: 야간 스위트`.
- **`ci-guard` 구조:** `on`은 `workflow_call`뿐, 최상단 `permissions == {"contents": "read"}`, `guard` 잡의 `permissions == {"contents": "read", "checks": "read"}`.
- **`guard` 동작:** 임시 레포에 `refs/remotes/origin/master`를 두고 `DEFAULT_BRANCH=master`, `SHA`, `REPO`로 돌린다. 가짜 `gh api`는 정해 둔 check-runs JSON을 낸다. 기본 브랜치에 있고 끝난 `ci-ok`가 `success` 하나 → 0. 기본 브랜치에 없는 커밋 → 1, 출력에 「기본 브랜치에 없다」. 먼저 끝난 `success`, 나중에 끝난 `failure` → 1. 먼저 `failure`, 나중에 `success` → 0. `ci-ok`가 없음 → 1, 출력에 `push`.

`tests/plugin-files.test.sh`(검사 이름 `ci-periodic`, `ci-guard`): 두 파일이 있다. 머리 주석에 `waypoint:ci`가 있다. `periodic.yml` 머리 주석에 「관문이 아니다」가 있다. `release-guard.yml` 머리 주석에 `checks: read`와 `needs: guard`가 있다(부르는 법).

- [ ] **Step 2: 테스트가 실패하는지 본다**

Run: `sh tests/ci-templates.test.sh`
Expected: `FAIL ci-periodic...`, `FAIL ci-guard...`

- [ ] **Step 3: `plugin/templates/ci/periodic.yml`을 쓴다**

- 머리 주석: 관문이 아니다. 발견이나 실패는 이슈로만 알리고 워크플로는 성공으로 끝난다. 그래서 기본 브랜치 검사 상태(`waypoint:ci`)에 걸리지 않는다.
- 트리거: `schedule`의 `cron: '17 3 * * 1'`(주 1회 취약점 스캔), 야간 cron은 주석, `workflow_dispatch`. `concurrency: {group: periodic, cancel-in-progress: false}`.
- `vuln-scan`(20분): 체크아웃 뒤 한 단계에서 `docker run --rm -v "$PWD:/src" ghcr.io/google/osv-scanner:v2.7.1 scan source -r /src`의 종료 코드를 받아 `result`를 내고, 출력을 잡 요약(`$GITHUB_STEP_SUMMARY`)에 붙인다. 이 단계는 실패로 끝나지 않는다.
- `nightly`(60분): 자리 표시. `if: ${{ false }}`이고, 켤 때 바꿀 조건(`github.event.schedule == '<야간 cron>' || github.event_name == 'workflow_dispatch'`)을 주석으로 둔다.
- `report`(5분, `if: always()`): `env`로 `SCAN_JOB`, `SCAN_RESULT`, `NIGHTLY_JOB`, `RUN_URL`, `REPO`, `GH_TOKEN`을 받는다. 알릴 것마다 `gh issue list -R "$REPO" --state open --json number,title`에서 제목이 같은 이슈를 jq로 찾아, 있으면 `gh issue comment`, 없으면 `gh issue create`. 본문은 실행 URL과 한 줄 이유. 라벨은 쓰지 않는다(없는 라벨이면 `gh`가 실패한다).

- [ ] **Step 4: `plugin/templates/ci/release-guard.yml`을 쓴다**

- 머리 주석: 출시 워크플로의 첫 잡으로 부른다. 부르는 예(`guard: uses: ./.github/workflows/release-guard.yml` + `permissions: {contents: read, checks: read}`, 나머지 잡은 `needs: guard`). 관문 워크플로에 `push` 트리거가 있어야 태그 커밋에 `ci-ok`가 생긴다.
- `guard`(5분): 체크아웃 `fetch-depth: 0`. `env`로 `SHA: ${{ github.sha }}`, `DEFAULT_BRANCH: ${{ github.event.repository.default_branch }}`, `REPO`, `GH_TOKEN`. `git merge-base --is-ancestor "$SHA" "refs/remotes/origin/$DEFAULT_BRANCH"`를 확인하고, `gh api "repos/$REPO/commits/$SHA/check-runs?check_name=ci-ok&filter=all&per_page=100"`에서 `status == "completed"`인 것을 `completed_at`으로 정렬해 마지막 것의 `conclusion`이 `success`인지 본다. 없으면 `push` 트리거를 확인하라는 문장과 함께 실패한다. 순서는 API 응답 순서에 기대지 않는다.

- [ ] **Step 5: 실제 API 응답을 한 번 확인한다**

`gh api "repos/bingoring/tokens-are-running-out/commits/$(gh api repos/bingoring/tokens-are-running-out/commits/main --jq .sha)/check-runs?filter=all&per_page=100" --jq '[.check_runs[] | {name, status, conclusion, completed_at}]'`로 필드 이름과 값이 Step 4의 가정과 맞는지 본다(공개 레포, 읽기만). 맞지 않으면 Step 4와 테스트 JSON을 실측대로 고친다.

- [ ] **Step 6: 테스트가 통과하는지 본다**

Run: `for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done`
Expected: `FAILED` 줄 없음

- [ ] **Step 7: 커밋**

```bash
git add plugin/templates/ci/periodic.yml plugin/templates/ci/release-guard.yml tests/ci-templates.test.sh tests/plugin-files.test.sh
git commit -m "feat(plugin): CI 주기 검사와 출시 확인 템플릿" && git push
```

---

### Task 4: `waypoint:ci` 스킬, stage 한 문장, README

**Files:**
- Create: `plugin/skills/ci/SKILL.md`, `plugin/skills/ci/blocks.md`, `plugin/skills/ci/sources.md`
- Modify: `plugin/skills/stage/SKILL.md`(「검토 요약」의 `테스트:` 줄), `README.md`(스킬 표, 트리 주석), `tests/plugin-files.test.sh`

**Interfaces:**
- Consumes: Task 1~3의 파일 이름, 잡 이름, 출력 형식, 블록 id
- Produces: 스킬 절 이름. 나중의 자동 진행 PR이 「기본 브랜치 검사 상태」와 「약속」을 이 이름으로 가리킨다.

- [ ] **Step 1: 측정 명령을 실제 레포에 돌려 본다**

공개 레포 tokens-are-running-out의 `ci.yml`로 시간 예산 명령과 멈춤 판정 명령을 돌려 출력이 나오는지 본다(읽기만).

```bash
gh run list -R bingoring/tokens-are-running-out --workflow ci.yml --event pull_request --status completed --limit 10 --json startedAt,updatedAt \
  --jq '[.[] | ((.updatedAt | fromdateiso8601) - (.startedAt | fromdateiso8601))] | sort | {n: length, median: (if length == 0 then null elif length % 2 == 1 then .[length/2|floor] else (.[length/2-1] + .[length/2]) / 2 end), max: max}'
gh run list -R bingoring/tokens-are-running-out --workflow ci.yml --branch main --event push --status completed --limit 1 --json conclusion,headSha,url
```

오류가 나면 실측대로 고친 명령을 스킬에 쓴다.

- [ ] **Step 2: 실패하는 테스트를 쓴다** (`tests/plugin-files.test.sh`)

- `ci-skill`: 세 파일이 있다. `SKILL.md` frontmatter에 `name: ci`, 안내문(`$GUARD`)이 있다. 절 `## 언제 쓰는가`, `## 약속`, `## 검사 명령`, `## 블록 감지`, `## 단계 판정`, `## 조합 절차`, `## PR 두 개`, `## 시간 예산`, `## 기본 브랜치 검사 상태`, `## 배포 트리거`, `## 결과 기록`이 있다. 문자열 `${CLAUDE_PLUGIN_ROOT}/templates/ci/pr.yml`, `periodic.yml`, `release-guard.yml`, `check.sh`, `${CLAUDE_PLUGIN_ROOT}/skills/ci/blocks.md`, `chmod +x scripts/check`, `--event push`, `이슈로만`, `ci-ok`, `15분`이 있다.
- `ci-head-example`: `SKILL.md`에 채운 머리 주석 예가 하나 이상 있고 모두 Global Constraints의 정규식에 맞는다.
- `ci-blocks`: `blocks.md`에 블록 id 여섯 개, `초기`·`성장`·`성숙`, `공개 근거 없음`이 있다.
- `ci-sources`: `sources.md`에 `조회일`과, 템플릿에 쓴 버전 `v7.0.1`, `v2.7.1`, `v8.30.1`이 모두 있다(템플릿에서 버전을 뽑아 대조한다).
- `ci-budget-link`: `SKILL.md`의 상한과 `inspector-brief-template.md`의 대기 합계가 둘 다 `15분`이다(한쪽을 바꾸면 다른 쪽도 바꾸라는 설계 5.3절 2).
- `stage-check-line`: stage 스킬의 `테스트:` 줄에 `scripts/check`가 있다.
- `readme-ci`: README에 `` | `waypoint:ci` | ``가 있다.

- [ ] **Step 3: 테스트가 실패하는지 본다**

Run: `sh tests/plugin-files.test.sh`
Expected: `FAIL ci-skill...` 등

- [ ] **Step 4: `plugin/skills/ci/blocks.md`를 쓴다**

설계 5.4절(공통 블록), 5.5절(구성 요소 블록 여섯, 제목에 블록 id), 5.2절 품질 수준 표, 5.6절(검사를 어디에 둘지)을 옮긴다. 칸마다 끝에 근거 id(`sources.md`의 id) 또는 `공개 근거 없음`·`설계자`를 붙인다. 설계 문장을 바꾸지 않고, 표의 「감지」 줄은 SKILL의 「블록 감지」가 구체 신호를 담으므로 짧게 둔다.

- [ ] **Step 5: `plugin/skills/ci/sources.md`를 쓴다**

표: `id | 사실 | 출처 URL | 조회일 | 확인 수준 | 쓰는 곳`. 설계 3절의 행을 옮기고 id를 붙인다(예: `G-SWE23`, `G-COV`, `SHOPIFY-CI`, `GH-PATHS`, `GH-BILLING`). 도구 버전 세 개와 SHA를 같은 표에 둔다. 「미확인 사항」 절에 설계 9절의 항목을 옮기고, Task 2 Step 1과 Task 3 Step 5에서 확인한 것은 확인 결과와 날짜로 바꾼다. 「다시 조회할 때」 절: 바꿀 곳을 id로 `blocks.md`와 템플릿에서 찾는 법(`grep -n '<id>'`).

- [ ] **Step 6: `plugin/skills/ci/SKILL.md`를 쓴다**

frontmatter `name: ci`, description에 「CI 구축·CI 보강·CI 단계 올리기 스테이지, 블록 감지, 단계 판정, 검사 명령(`scripts/check`), 시간 예산, 기본 브랜치 검사 상태」. 첫 줄에 안내문. 절별 결정:
- **언제 쓰는가:** 설계 5.9절 표(세 종류, 만드는 때, 하는 일)와 우선순위 네 줄. 중재자가 없는 세션도 같다.
- **약속:** 설계 5.3절 1~6을 번호 그대로. 2의 상한 15분은 검수자의 CI 대기와 묶여 있다는 문장. 4는 「검사 명령」으로, 5는 「기본 브랜치 검사 상태」로 넘긴다. 6의 네 가지 변경 목록.
- **검사 명령:** 담는 것과 담지 않는 것, 템플릿 복사(Read → Write로 `scripts/check`, 그다음 `chmod +x scripts/check`), 태스크 실행기가 있으면 얇은 래퍼, CI는 부르지 않는 이유, `CLAUDE.md`에 적지 않는 이유. 작업 쪽 규칙은 `waypoint:stage`의 「검토 요약」을 가리킨다.
- **블록 감지:** `git ls-files`로 신호 파일을 찾는 명령 하나와 블록별 신호 표(설계 5.5절의 「감지」를 파일 이름과 내용 조건으로 구체화). 어느 블록에도 맞지 않는 코드는 언어의 초기 검사만 두고 블록 목록에 적지 않는다.
- **단계 판정:** 설계 5.2절 표와 다시 판정하는 때. 신호를 모으는 명령(`gh release list --json tagName,isPrerelease,isDraft`, `git tag -l`, `gh run list`로 출시·배포 워크플로가 돈 적이 있는지, 워크플로의 `environment: production`, STATUS의 출시 스테이지 상태). 신호가 엇갈리면 낮은 단계를 제안하고 검토 요약의 가정으로 적는다.
- **조합 절차:** 템플릿 복사(`${CLAUDE_PLUGIN_ROOT}/templates/ci/`의 네 파일을 Read로 읽어 Write로), 자리 표시 채우기(`<기본 브랜치>`, `emit` 줄과 블록 잡, 머리 주석), 단계별로 남기고 지울 잡(초기: `secrets`·`deps-vuln`을 지우고, 출시 워크플로가 없으면 `push` 트리거도 지운다), `blocks.md` 표대로 블록 잡 채우기, 레포 고유 검사는 지우거나 낮추지 않고 잡으로 옮긴다, 복사한 뒤 `grep -n '<' .github/workflows/ci.yml scripts/check`로 남은 자리 표시를 찾는다.
- **PR 두 개:** 설계 5.9절.
- **시간 예산:** Step 1에서 확인한 명령. 목표와 상한, 넘을 때 줄이는 순서(설계 5.3절 2). 실행 시간은 실행 단위로 재며 `ci-ok`가 마지막 잡이라 거의 같다는 한 줄.
- **기본 브랜치 검사 상태:** 맡겨진 모호한 점의 결정. 관문 워크플로를 첫 줄로 찾는 명령과 Step 1의 `--event push --status completed --limit 1` 명령. `conclusion`이 `success`가 아니면 멈춘다. 관문 워크플로가 없거나 `push` 실행이 없으면 멈추지 않는다. `schedule`·`workflow_dispatch` 실행과 주기 워크플로는 보지 않고, 주기 검사의 실패는 이슈로만 다룬다. 자동 진행이 이 판정을 쓰는 자리는 자동 진행 쪽 수정에서 정한다는 한 줄(스킬 이름 형식 참조 없이).
- **배포 트리거:** 설계 5.7절 다섯 줄과 `release-guard.yml` 부르는 법.
- **결과 기록:** 머리 주석 형식, 채운 예(`# waypoint-ci: 블록=mobile,server,content,contract 단계=성장 판정=2026-12-01 근거=TestFlight 내부 배포와 스테이징 서버`), 스테이지 문서와 워크플로 주석에 관문에서 옮긴 검사를 적는다.

- [ ] **Step 7: stage 스킬과 README를 고친다**

stage 「검토 요약」의 `테스트:` 줄 끝에 한 문장: `레포에 \`scripts/check\`가 있으면 결과 검토 전에 돌리고 그 결과를 적는다(예: \`테스트: scripts/check → 5단계 통과\`, \`waypoint:ci\`의 「검사 명령」).` README 스킬 표의 `waypoint:worker` 줄 아래에 `| \`waypoint:ci\` | CI를 만들거나 고치는 스테이지(구축·보강·단계 올리기)에서 |`, 트리 주석의 스킬 수를 10개로.

- [ ] **Step 8: 테스트가 통과하는지 본다**

Run: `for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done`
Expected: `FAILED` 줄 없음. `framework-split`이나 `xref`가 실패하면 그 줄을 고친다(Global Constraints).

- [ ] **Step 9: 커밋**

```bash
git add plugin/skills/ci plugin/skills/stage/SKILL.md README.md tests/plugin-files.test.sh
git commit -m "feat(plugin): CI 표준 스킬 waypoint:ci" && git push
```

---

### Task 5: 전체 검증과 PR

**Files:** 없음(고칠 것이 나오면 해당 Task의 파일)

- [ ] **Step 1: 레포 테스트 전체와 플러그인 검증**

```bash
for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done
claude plugin validate . && claude plugin validate plugin
```

Expected: `FAILED` 줄 없음, validate 두 번 통과.

- [ ] **Step 2: actionlint(오너가 승인했을 때만)**

`actionlint plugin/templates/ci/*.yml`. 자리 표시 `<기본 브랜치>` 같은 의도된 값 말고 표현식·문법 지적이 없어야 한다. 지적이 나오면 고치고 Step 1부터 다시.

- [ ] **Step 3: 독립 리뷰**

새 서브에이전트(가장 강한 모델)에게 설계 5.3·5.4·5.7·5.8절과 브랜치 diff를 주고, 위 Review Focus 다섯 경우와 「집계 잡이 실패한 검사를 성공으로 보고하는 경로」를 찾게 한다. 결과를 받아 고칠 것은 고치고 Step 1을 다시 돈다.

- [ ] **Step 4: PR을 연다**

```bash
git pull --rebase origin master && git push --force-with-lease
gh pr create --base master --head feat/ci --title "feat(plugin): 프로젝트 성격별 CI 표준(waypoint:ci)" --body-file <본문 파일>
```

본문(한국어): 한 일, 설계 링크, 오너가 정한 것 1~3의 결정, 테스트 결과, PR #8과의 충돌 지점(stage `테스트:` 줄, README 스킬 표), 범위 밖으로 남긴 것(설계 5.10절의 자동 진행 쪽 수정, 거기서 「기본 브랜치 검사 상태」를 가리킬 것). 트레일러와 AI 서명은 넣지 않는다.

---

## 실행 방식

**추천: Native.** Task가 다섯 개이고, 블록 id·잡 이름·출력 형식을 Task끼리 그대로 이어 받으므로 한 세션이 이어서 쓰는 편이 어긋날 위험이 적다. 결과물은 대부분 문서와 템플릿이고, 잘못되면 관문이 조용히 뚫리는 부분은 동작 테스트가 막는다. 마지막에 독립 리뷰어 한 명(Task 5 Step 3)이 브랜치 전체를 본다.
