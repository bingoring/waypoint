# Waypoint

AI가 제안하고 사람이 승인하는 게이트를 거쳐 개발을 진행하는, Markdown 문서 중심의 개발 라이프사이클 프레임워크다. Claude Code 플러그인(`waypoint@waypoint`)으로 배포한다.

## 무엇을 하는가

- **스테이지 문서와 승인 게이트:** 개발의 각 단계(스테이지)는 Markdown 문서 하나로 표현한다. AI가 계획과 결과를 문서에 쓰면 사람이 검토하고 승인해야 다음으로 넘어간다. 문서가 단일 진실 공급원이다.
- **STATUS 한 장:** 각 프로젝트의 `docs/waypoint/STATUS.md`는 「스테이지 한 줄 = 카드 한 장」인 표다. 세션을 시작할 때마다 이 표의 요약이 자동으로 주입된다.
- **결정 로그와 리뷰 게이트:** 중요한 결정은 `DECISIONS.md`에 근거와 탈락 대안까지 남긴다. 코드는 Operations에 들어가기 전에, 작성자와 컨텍스트가 분리된 독립 리뷰어의 검토를 거친다.
- **병렬 세션:** 데스크톱 앱에서는 중재자 세션 하나가 오너의 창구가 되고, 스테이지마다 작업 세션을 따로 띄워 worktree에서 병렬로 진행한다.
- **보드(선택):** STATUS를 GitHub Project 보드와 스테이지 이슈로 한 방향 동기화해서 칸반으로 볼 수 있다. 원본은 언제나 STATUS다.

## 설치

Claude Code에서 마켓플레이스를 등록하고 플러그인을 사용자 범위로 설치한다. 기기마다 한 번만 하면 모든 레포에 적용된다.

```bash
claude plugin marketplace add bingoring/waypoint
claude plugin install waypoint@waypoint
```

플러그인은 `version`을 두지 않고 이 레포 기본 브랜치의 커밋을 따라간다. 새 커밋을 받으려면 다음을 실행한다.

```bash
claude plugin marketplace update waypoint
claude plugin update waypoint@waypoint
```

업데이트는 새로 여는 세션부터 적용된다.

설치하면 세션이 시작될 때(`startup`·`resume`·`clear`·`compact`) SessionStart 훅이 다음을 주입한다.
- 핵심 규칙(`plugin/core-rules.md`)
- 메인 체크아웃 경로
- STATUS 요약(상태별 스테이지 수, 오너 할 일 수)

`docs/waypoint/STATUS.md`가 없는 레포에서는 아무것도 출력하지 않는다. 여러 레포를 담은 상위 디렉터리에서 시작한 세션에는, 바로 아래 waypoint 레포들의 경로와 요약을 함께 알려 준다. compact 뒤에도 핵심 규칙이 다시 들어가므로 긴 세션에서도 규칙이 유실되지 않는다.

## 새 프로젝트 시작하기

새 프로젝트 레포의 루트(기본 브랜치)에서 Claude Code 세션을 열고 `waypoint:init` 스킬을 쓰라고 요청한다. 스킬이 다음을 만든다.

| 만드는 것 | 위치 |
|---|---|
| 문서 골격 | `docs/waypoint/{01-inception,02-construction,03-operations}/` |
| 현황과 결정 로그 | `docs/waypoint/STATUS.md`, `docs/waypoint/DECISIONS.md` |
| 플러그인 설정 | `.claude/settings.json`(마켓플레이스와 `enabledPlugins`) |
| git 훅 | `.githooks/commit-msg`, `.githooks/pre-commit` (`git config core.hooksPath .githooks`) |
| 세션 안내 | `CLAUDE.md`의 Waypoint 블록 |
| 보드(원할 때) | GitHub Project 보드, `.githooks/pre-push`, `.githooks/board-sync.sh` |

그다음 새 세션을 열어 `<waypoint>` 블록이 주입되는지 확인하고, `waypoint:start`로 첫 스테이지(1-1)를 시작한다.

옛 방식(waypoint를 `docs/dlc` 서브모듈로 넣고 문서를 이 레포의 `projects/`에 두던 방식)으로 진행하던 프로젝트는 init을 쓰지 않는다. [이전 절차(절차 M)](docs/superpowers/plans/2026-11-24-plugin-split.md)로 문서를 이력과 함께 각 레포의 `docs/waypoint/`로 옮긴다.

## 일하는 방식

### 라이프사이클

| Phase | 내용 | 대표 스테이지 |
|---|---|---|
| 1 — Inception (What) | 기획, 도메인 모델, 아키텍처 결정 | 1-1 Context Synthesis, 1-2 Domain Model, 1-3 Architecture Decision ⚠️ |
| 2 — Construction (How) | 레이어·기능별 구현. 로직·화면·알고리즘·콘텐츠를 만드는 스테이지는 코딩 전에 Build Spec을 쓴다 | 2-1, 2-2, … |
| R — Review 🔍 | 작성자와 분리된 독립 리뷰어의 코드 리뷰 | R-1 Independent Code Review |
| 3 — Operations (Ship) | 배포와 운영 | 3-1 Deployment, 3-2 Monitoring |

`⚠️`가 붙은 스테이지는 비가역 게이트라서 승인 전에 추가 체크리스트를 확인한다.

### 스테이지 상태

| 상태 | 뜻 |
|---|---|
| `PENDING` | 시작 전 |
| `IN_PROGRESS` | AI가 계획을 쓰거나, 계획 승인 뒤 구현하는 중 |
| `AI_PROPOSED` | 오너가 검토할 차례(계획 검토 또는 결과 검토) |
| `HUMAN_APPROVED` | 결과는 승인되었고 PR 머지를 기다리는 중 |
| `MERGED` | 스테이지의 PR이 기본 브랜치에 머지되어 끝남 |
| `DEFERRED` | 오너가 보류함 |

같은 줄기(STATUS의 「줄기」 칸, 빈 칸은 본줄기)에서 바로 위에 있는 스테이지의 **계획**이 승인되면 그 아래 스테이지를 시작할 수 있다. 결과 승인이나 머지를 기다리지 않고, 줄기가 다른 스테이지끼리는 서로 기다리지 않는다. 줄기를 넘어 기다려야 하면 「기다림」 칸에 `<ID> 계획`을 적는다. 단, 리뷰 게이트(🔍)의 결과가 승인되기 전에는 Operations를 시작하지 않는다. 자세한 조건은 `waypoint:stage`의 「시작 조건」에 있다.

### 브랜치와 문서 커밋

- **스테이지 작업:** 모든 스테이지는 worktree의 작업 브랜치와 PR로 진행한다. 메인 체크아웃은 늘 기본 브랜치에 둔다.
- **공유 문서:** `STATUS.md`, `DECISIONS.md`, 핸드오프(`docs/waypoint/inputs/`)는 메인 체크아웃에서 기본 브랜치로 바로 커밋하고 push한다. pre-commit 훅이 작업 브랜치에서 이 파일들을 커밋하는 것을 막는다.
- **스테이지 문서:** 스테이지 문서, Build Spec, 리뷰 문서는 작업 브랜치에 실어 PR과 함께 머지한다.
- **브랜치 최신화:** PR 브랜치를 base에 맞출 때는 rebase만 하고 `push --force-with-lease`한다. base를 기능 브랜치에 merge하지 않는다.
- **커밋 메시지:** conventional commit 한 줄로 쓰고 `Co-Authored-By`, `Generated with Claude Code` 같은 공동작업 트레일러를 넣지 않는다. commit-msg 훅이 거부한다.

### 중재자와 작업 세션 (데스크톱 앱)

1. 데스크톱 앱에서 레포의 메인 체크아웃으로 세션을 열고 `/waypoint:mediator`를 부른다. 그 세션이 중재자가 된다.
2. 중재자는 일을 나누어 스테이지마다 작업 세션을 시작하고, 작업 세션의 보고를 받아 STATUS를 고친다. 코드나 스테이지 문서는 고치지 않으므로 언제든 오너의 질문에 답할 수 있다.
3. 작업 세션은 `waypoint:worker` 규칙에 따라 자기 worktree에서 일하고, 보고·질문·검토 요청을 중재자에게 보낸다. STATUS와 DECISIONS는 중재자만 고친다.
4. 코드 스테이지의 결과 검토가 올라오면, 중재자는 검수자 서브에이전트에게 검토 요약의 주장이 PR diff·CI·리뷰 기록과 맞는지 대조하게 하고, 그 판정(바로 승인 가능·확인 필요·보류)을 붙여 오너에게 올린다. 판정은 조언이고 승인은 오너가 한다.
5. 검토를 기다리는 스테이지가 `CLAUDE.md`의 「검토 대기 상한」(기본 3) 이상이면, 중재자는 새 작업을 시작하지 않는다.

중재자 없이 세션 하나로 진행해도 된다. 그때는 `waypoint:start`로 이어 갈 스테이지를 고르고 같은 규칙을 따른다.

### 자동 진행 (데스크톱 앱)

오너가 자리를 비운 동안 중재자가 정해진 기준과 예산 안에서 계획 승인, 결과 승인, 머지를 대신한다.

- **명령:** 중재자 세션에서 `/waypoint:auto`로 시작하거나 재개하고, `/waypoint:auto 멈춤`으로 멈춘다. 기준과 예산은 `/waypoint:auto-config`로 보고 고친다.
- **기준과 예산:** 레포의 `docs/waypoint/AUTO.md`에 영역별(기획, 디자인, 콘텐츠, 아키텍처·인프라, 품질, 지출) 기준을, 계정의 `~/.claude/waypoint/auto.md`에 사용량 멈춤 지점·동시 작업 수·모델을 둔다. 처음 `/waypoint:auto`를 쓸 때 물어서 만든다.
- **맡김:** 항목마다 「맡김」을 고를 수 있다. AI가 정한 것은 DECISIONS에 `[자동·맡김]`·`[자동]` 항목으로 남고, `/waypoint:auto-config`에서 기준으로 고정할 수 있다. 지출 항목은 맡길 수 없다.
- **늘 오너를 기다리는 일:** 새 구매·결제, 공개·운영 배포, 비가역 결정(`⚠️`)과 리뷰 게이트(`🔍`), 보호 경로(워크플로, 훅, `.claude/`, `CLAUDE.md`, `AUTO.md`, 배포 설정, 마이그레이션)를 바꾸는 PR은 STATUS 「오너 할 일」의 대기열에 올라간다.
- **작업:** 앱은 오너가 말한 턴에서만 세션을 시작하므로, 스테이지 작업은 worktree 서브에이전트가 한다. 서브에이전트의 완료 알림과 20~30분 간격의 깨우기가 진행을 이어 간다.
- **복귀 보고:** 돌아와 처음 말하면 멈춘 이유와 쓴 사용량, 머지한 PR과 되돌리는 명령, 대기열, 새로 만든 스테이지, 영역별로 묶은 「AI가 정한 것」을 먼저 보여 준다.

### 보드 (선택)

보드를 붙인 레포에서는 STATUS를 기본 브랜치에 push할 때 pre-push 훅이 동기화를 시작한다. 동기화는 GitHub Project 보드의 카드와 스테이지 이슈를 STATUS에 맞춘다. 스테이지가 `MERGED`가 되면 이슈를 닫는다. 동기화는 STATUS에서 보드로 한 방향만 일어나므로 상태는 보드가 아니라 STATUS에서 바꾼다.

스테이지 이슈의 체크리스트에서는 끝난 항목마다 결과물(커밋, 문서, 테스트 결과)을 볼 수 있다. 화면이 바뀐 항목에는 바꾸기 전과 바꾼 뒤의 화면 사진을 이슈에 직접 첨부한다. 공개 레포에서는 사진도 공개되므로 예제 데이터로만 찍고, 올리기 전에 한 장씩 확인한다. 규칙은 `waypoint:stage`의 「작업 결과물」에 있다.

보드에는 `gh`(토큰에 `project` 권한, `gh auth refresh -s project`)와 `jq`가 필요하다. 화면 사진을 첨부하려면 `gh`가 2.99.0 이상이어야 한다(`brew upgrade gh`). 동기화에 실패하면 다음 세션 시작 때 알려 준다.

## 스킬

| 스킬 | 언제 쓰는가 |
|---|---|
| `waypoint:init` | 새 프로젝트 레포를 waypoint에 연결할 때 |
| `waypoint:start` | 세션을 시작하거나 다음에 이어 갈 스테이지를 고를 때 |
| `waypoint:stage` | 스테이지 문서를 쓰거나 고칠 때, 상태를 바꿀 때, 게이트 답을 기록할 때 |
| `waypoint:build-spec` | 로직·화면·알고리즘·콘텐츠를 만드는 스테이지에서 코딩 전에 구현 스펙을 쓸 때 |
| `waypoint:review-gate` | Construction을 마치고 Operations에 들어가기 전 독립 코드 리뷰를 할 때 |
| `waypoint:decisions` | 중요한 결정을 DECISIONS.md에 남길 때 |
| `waypoint:git` | 커밋·push, 스테이지 브랜치·worktree·PR, 문서 커밋, 보드 동기화를 다룰 때 |
| `waypoint:mediator` | 데스크톱 앱에서 중재자 세션을 맡을 때(`/waypoint:mediator`) |
| `waypoint:worker` | 중재자가 시작한 작업 세션이 처음과 compact 뒤에 읽을 때 |
| `waypoint:ci` | CI를 만들거나 고치는 스테이지(CI 구축·보강·단계 올리기)에서 블록과 단계를 정하고 템플릿을 조합할 때 |
| `waypoint:auto` | 중재자 세션에서 자동 진행을 시작·재개하거나 멈출 때(`/waypoint:auto`) |
| `waypoint:auto-config` | 자동 진행의 기준과 예산을 보고 고칠 때, AI가 정한 것을 기준으로 고정할 때(`/waypoint:auto-config`) |

항상 지켜야 하는 규칙은 스킬이 아니라 [`plugin/core-rules.md`](plugin/core-rules.md)에 있고, 세션마다 주입된다.

## 이 레포의 구조

```
waypoint/
├── .claude-plugin/marketplace.json   # 마켓플레이스. 플러그인 하나(source: ./plugin)
├── plugin/                           # 플러그인 본체(설치하면 이 디렉터리만 복사된다)
│   ├── core-rules.md                 # 항상 주입되는 핵심 규칙
│   ├── skills/                       # waypoint:* 스킬 12개
│   ├── hooks/hooks.json              # SessionStart 훅
│   ├── scripts/                      # session-context, status-check, board-setup, board-sync
│   ├── githooks/                     # 프로젝트에 복사하는 commit-msg, pre-commit, pre-push
│   └── templates/                    # STATUS·스테이지·게이트·리뷰·Build Spec·CLAUDE.md 블록·CI 템플릿
├── tests/                            # 플러그인 스크립트 테스트(설치 대상 아님)
├── docs/superpowers/                 # waypoint 자체의 설계(specs)와 구현 계획(plans)
└── FRAMEWORK.md, _templates/, STATUS.template.md, projects/   # 옛 방식. 이전이 끝나면 지운다
```

**이전 중인 프로젝트:** 2026-11-30 기준으로 shadow, tokens-are-running-out, duty, forin은 각 레포의 `docs/waypoint/`로 옮겼다(`projects/<이름>/MOVED.md`에 새 위치가 있다). app-factory는 이전을 진행하고 있다. 이전이 모두 끝나면 `FRAMEWORK.md`, `_templates/`, `STATUS.template.md`, `projects/`를 지운다.

## 플러그인 개발

- **반영 시점:** 플러그인은 기본 브랜치의 커밋을 따라가므로, 머지하는 순간 모든 레포에 적용된다. 그래서 `plugin/`을 바꾸는 일은 PR로 올리고 검토한 뒤 머지한다.
- **로컬 시험:** 머지 전에는 `claude --plugin-dir <이 레포>/plugin`으로 세션을 띄워 시험한다.
- **테스트:** 레포 루트에서 다음을 실행한다.

  ```bash
  for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done
  claude plugin validate . && claude plugin validate plugin
  ```

- **커밋 규칙:** 트레일러 금지, conventional commit 한 줄. 이 레포 자신도 `git config core.hooksPath .githooks`를 쓴다.

## 설계 문서

| 단계 | 설계 | 구현 계획 |
|---|---|---|
| 1. 플러그인 전환과 프로젝트 문서 분리 | [design](docs/superpowers/specs/2026-11-24-plugin-split-design.md) · [FRAMEWORK 분할 대조표](docs/superpowers/specs/2026-11-24-framework-split-map.md) | [plan](docs/superpowers/plans/2026-11-24-plugin-split.md) |
| 2. STATUS 정리 | [design](docs/superpowers/specs/2026-11-25-status-cleanup-design.md) | [plan](docs/superpowers/plans/2026-11-26-status-cleanup.md) |
| 3. 중재자와 작업 세션 | [design](docs/superpowers/specs/2026-11-25-mediator-sessions-design.md) | [plan](docs/superpowers/plans/2026-11-26-mediator-sessions.md) |
| 4. 보드 동기화 | [design](docs/superpowers/specs/2026-11-25-board-sync-design.md) | [plan](docs/superpowers/plans/2026-11-26-board-sync.md) |
| 5. 자동 진행 모드 | [design](docs/superpowers/specs/2026-11-30-auto-mode-design.md) | [plan](docs/superpowers/plans/2026-12-01-auto-mode.md) |
