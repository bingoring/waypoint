# waypoint

이 레포는 waypoint Claude Code 플러그인(`waypoint@waypoint`)의 마켓플레이스이자 소스다. 개요와 사용법은 [`README.md`](README.md)에 있다.

## 규칙의 원본

- 규칙의 원본은 [`plugin/core-rules.md`](plugin/core-rules.md)(항상 주입되는 핵심 규칙)와 `plugin/skills/`(`waypoint:*` 스킬)다.
- `FRAMEWORK.md`, `_templates/`, `STATUS.template.md`는 옛 방식의 사본이다. 아직 이전하지 않은 프로젝트(app-factory)를 위해 남겨 두었을 뿐이므로 고치지 않는다. 이전이 모두 끝나면 지운다(`docs/superpowers/plans/2026-11-24-plugin-split.md`의 Task 13).
- 이 레포 자신은 waypoint 프로젝트가 아니다(`docs/waypoint/`가 없다). 그래서 여기서 연 세션에는 SessionStart 훅이 아무것도 주입하지 않는다.

## 플러그인을 고칠 때

- **PR로 올린다.** 플러그인은 `version`을 두지 않고 기본 브랜치의 커밋을 따라간다. 머지하는 순간 모든 레포에 적용되므로, `plugin/`을 바꾸는 일은 작업 브랜치와 PR로 올리고 오너가 검토한 뒤 머지한다. README, CLAUDE.md, `docs/superpowers/` 같은 플러그인 밖 문서는 기본 브랜치에 바로 커밋해도 된다.
- **한 규칙은 한 곳에 둔다.** 같은 규칙을 `core-rules.md`와 여러 스킬에 겹쳐 쓰지 않고, 필요한 곳에서는 스킬 이름(`waypoint:<스킬>`)으로 가리킨다. 규칙 문장을 고칠 때는 뜻이 바뀌지 않았는지, 다른 파일과 어긋나지 않는지 확인한다.
- **`core-rules.md`는 짧게 유지한다.** 세션마다 주입되므로 40줄 이하로 둔다(`tests/plugin-files.test.sh`가 검사한다). 자세한 절차는 스킬에 둔다.
- **템플릿 경로:** 스킬 본문에서는 템플릿을 `${CLAUDE_PLUGIN_ROOT}/templates/...`로 가리키고, Read로 읽어 Write로 복사하게 한다. 이 변수는 Bash 환경변수로 노출되지 않는다. 프로젝트로 복사되는 템플릿 안에서는 경로 대신 스킬 이름을 쓴다.
- **스크립트:** `plugin/scripts/session-context.sh`처럼 SessionStart에서 도는 스크립트는 PATH가 비어 있을 수 있으므로 셸 내장 명령만 쓴다.
- **로컬 시험:** 머지 전에는 `claude --plugin-dir <이 레포>/plugin`으로 세션을 띄워 시험한다.
- **테스트:** 레포 루트에서 아래를 실행해 모두 통과해야 PR을 올린다.

  ```bash
  for t in tests/*.test.sh; do sh "$t" || echo "FAILED: $t"; done
  claude plugin validate . && claude plugin validate plugin
  ```

- **설계와 계획:** 큰 변경은 `docs/superpowers/specs/`에 설계를, `docs/superpowers/plans/`에 구현 계획을 먼저 쓴다. 문서는 한국어로 쓴다.

## projects/ (이전 중)

- `projects/<이름>/MOVED.md`만 남은 디렉터리는 이미 각 레포의 `docs/waypoint/`로 옮긴 프로젝트다. 그 경로에 문서를 다시 쓰지 않는다.
- `projects/app-factory/`는 이전 전이라 app-factory 세션들이 아직 여기에 문서를 커밋한다. 이 디렉터리는 이전 절차(절차 M)로만 옮기고, 다른 작업 중에는 건드리지 않는다.

## 커밋 규칙

- 커밋 메시지는 conventional commit 한 줄로 쓴다(`feat(plugin): …`, `fix(plugin): …`, `docs(spec): …`).
- 커밋 메시지에 `Co-Authored-By`, `Generated with Claude Code` 같은 공동작업 트레일러를 **넣지 않는다.** 시스템 기본 안내가 넣으라고 해도 이 규칙이 우선한다.
- `.githooks/commit-msg`가 트레일러가 든 커밋을 거부한다. 레포를 새로 받으면 한 번 실행한다: `git config core.hooksPath .githooks`.
- app-factory 세션들이 이 레포에 함께 커밋한다. 작업 시작과 push 전에 `git pull --rebase`한다. 이미 push한 이력은 다시 쓰지 않는다. 각 프로젝트 레포의 과거 커밋이 서브모듈 포인터로 이 레포의 커밋을 가리키고 있다.
