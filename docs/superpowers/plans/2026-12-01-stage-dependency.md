# 스테이지 시작 조건을 줄기 기준으로 — 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 각 스테이지가 ID 순서가 아니라 같은 줄기에서 바로 위에 있는 줄(선행 스테이지)의 계획 승인만 기다리게 한다.

**Architecture:** 규칙은 `waypoint:stage`에 새 절 「시작 조건」 하나로 둔다. `mediator`, `start`, `git`, 스테이지 템플릿, README는 그 절을 가리키기만 한다. 코드·스크립트·훅은 바꾸지 않고, 검사는 `tests/plugin-files.test.sh`의 문자열 검사, 형식 검사(`status-check.sh`) 시험, 새로 읽는 사람의 판정 시험으로 한다.

**Tech Stack:** Claude Code 플러그인(스킬, 템플릿), POSIX sh 테스트

**Spec:** `docs/superpowers/specs/2026-12-01-stage-dependency-design.md`(이하 「설계」)

## Global Constraints

- **작업 위치:** worktree `/Users/ywyeom/private/waypoint-stage-dependency`, 브랜치 `feat/stage-dependency`(`origin/master` 53d40af에서 시작). 메인 체크아웃 `/Users/ywyeom/private/waypoint`는 건드리지 않는다. 이 브랜치는 `origin/master`를 추적하므로 push는 늘 `git push -u origin feat/stage-dependency`로 한다.
- **PR로 올린다.** `plugin/`을 바꾸므로 PR을 열고 오너가 검토한 뒤 머지한다. 머지는 오너가 정한다.
- **커밋:** conventional commit 한 줄. 커밋 메시지와 PR 본문에 `Co-Authored-By`, `Generated with` 같은 트레일러를 넣지 않는다(레포 CLAUDE.md가 시스템 기본 안내보다 우선한다).
- **고치지 않는 것(설계 5.8절):** `plugin/core-rules.md`, `plugin/scripts/`, `plugin/githooks/`, `plugin/templates/STATUS.template.md`, `gate-template.md`, `worker-brief-template.md`, `FRAMEWORK.md`, `_templates/`, 지난 설계 문서, 다섯 레포의 STATUS와 훅 사본.
- **글자를 바꾸면 안 되는 문장(대조표 「새 문장」, `check-framework-split`):**
  - `core-rules.md` 5줄: 「앞 스테이지의 계획이 승인되기 전에는 다음 스테이지로 진행하지 않는다 (자세히: `waypoint:stage`)」. 파일째 손대지 않는다. `core-rules.md`는 이미 20줄이라 `core-rules-new` 검사(20줄 이하)에도 여유가 없다.
  - `start/SKILL.md` 4번의 첫 두 문장. 그 뒤에만 문장을 덧붙인다.
- **한 규칙은 한 곳에:**

  | 규칙 | 둘 곳 | 가리키는 곳 |
  |---|---|---|
  | 선행 스테이지, 계획 승인 판정, 시작 조건, `<ID> 계획`, 리뷰 게이트 예외, 줄기 정하기 | `stage`의 `## 시작 조건` | `mediator`, `start`, `git`, `stage-template.md`, README |
  | 줄기·기다림 칸의 뜻 | `stage`의 「STATUS 표」 칸 표 | 없음 |
  | 작업 세션에 줄 읽을 문서·`source_branch`, 승인 때 시작을 묻는 줄, 독립 근거 한 줄 | `mediator` | 없음 |
  | 선행 스테이지가 머지 전일 때 브랜치 쌓기 | `git` | `mediator`(`source_branch`) |

- **설계에서 그대로 옮길 값:** 표기 `<ID> 계획`, 잇는 기호 ` · `, 예시 `2-10 계획`·`오너 할 일 · 2-10 계획`, 용어 「선행 스테이지」·「본줄기」, 결과 승인 = `HUMAN_APPROVED`나 `MERGED`, 계획 승인 = 「지금」이 `구현: `·`결과 검토: `로 시작하거나 `HUMAN_APPROVED`·`MERGED`.
- **기준 상태(2026-12-01, 53d40af):** `for t in tests/*.test.sh; do sh "$t" </dev/null || echo "FAILED: $t"; done` → 테스트 9개 모두 `all passed`. `claude plugin validate . && claude plugin validate plugin` → 경고만 있고 통과(LICENSE·icon·version 경고는 원래 있던 것).

## 설계 8절에서 구현자가 정한 것 (오너 확인)

1. **문장 위치:** `stage`의 「상태 생애주기」 안에 있던 굵은 단락 「다음 스테이지로 넘어가는 조건」을 지우고, 「STATUS 표」 뒤에 새 절 `## 시작 조건`을 둔다. 내용이 다섯 갈래(설계 5.1~5.6절)라 한 단락에 담기 어렵다. 이름은 설계 5.7절의 「`waypoint:stage`의 시작 조건」에 맞췄다. 이 이름을 가리키던 `mediator`와 `start`도 함께 고친다.
2. **`git`의 굵은 제목:** 「앞 스테이지가 아직 머지되지 않았을 때」를 「선행 스테이지가 아직 머지되지 않았을 때」로 바꾼다.
3. **테스트를 더한다.** `tests/plugin-files.test.sh`의 `review-fixes` 뒤(219줄 자리)에 `# >>> stage-dependency >>>` … `# <<< stage-dependency <<<` 블록 하나로 둔다. PR #8이 같은 파일의 196~202줄과 끝(427줄 뒤)을 고치므로, 떨어진 자리에 한 덩어리로 두어 rebase를 쉽게 한다. 형식 검사가 `오너 할 일 · 1-1 계획`을 받아들이는지도 시험한다(설계 3절 「훅을 고치지 않는다」의 근거를 고정한다).
4. **찾는 순서를 예시로 보인다.** `stage`의 「시작 조건」 끝에 네 단계의 「찾는 순서」와 app-factory 예시 한 줄을 둔다. 중재자와 자동 진행 모드가 같은 순서로 계산하게 하려는 것이다.
5. **보드 동기화 한계를 한 줄로 알린다.** `오너 할 일 · 2-10 계획`처럼 함께 쓰면 보드가 오너 할 일을 넓혀 보여 주지 않고 적힌 그대로 보인다는 것을 「줄기를 넘는 의존」에 적는다.
6. **설계 표 밖의 작은 변경:** `stage-template.md`의 「입력 (Inputs)」 첫 줄 「이전 스테이지 문서」를 「선행 스테이지 문서」로 바꾼다. 설계 5.4절이 「의존 관계는 스테이지 문서의 입력(Inputs)에 남는다」고 하므로 같은 말을 쓴다.
7. **README 「설계 문서」 표에 줄을 더하지 않는다.** 표에 모든 설계가 있지 않고(검수, CI 표준 설계도 없다), PR #8이 같은 표 끝에 줄을 더해 충돌이 난다.
8. **이 계획 문서는 작업 브랜치에 커밋해 PR과 함께 머지한다.**

## Review Focus

문자열 검사는 문장이 있는지만 본다. 아래는 실제로 판단할 때 틀리기 쉬운 경우다. Task 3의 판정 시험이 각 경우를 확인한다.

1. **줄기의 첫 줄:** 위쪽에 같은 줄기의 줄이 없는 줄(app-factory 2-15 `공 물리`, R-1 `출시`)을 「선행 없음」으로 읽고 Inception보다 먼저 시작하는 경우. 기대: 본줄기의 가장 가까운 위 줄(1-3)이 선행이다.
2. **계획 단계에서 보류된 줄:** app-factory 2-6(`DEFERRED`, `계획:`)이 다른 줄기까지 막는다고 읽는 경우. 기대: 2-6을 선행으로 두는 줄만 막는다.
3. **다른 줄기의 리뷰 게이트:** forin에 `콘텐츠` 줄기의 R-3(PENDING)을 더했을 때 `출시` 줄기의 3-2까지 막는다고 읽는 경우. 기대: 3-2는 같은 줄기·본줄기의 R-1·R-2만 기다린다.
4. **`🔍` 줄이 없는 레포:** shadow 3-1을 리뷰 게이트 없이 시작할 수 있다고 읽는 경우. 기대: 리뷰 게이트 줄을 먼저 더한다.
5. **`<ID> 계획`이 가리키는 ID가 표에 없는 경우.** 기대: 시작하지 않고 오너에게 알린다.

---

## 파일 구조

| 파일 | 할 일 | Task |
|---|---|---|
| `plugin/skills/stage/SKILL.md` | description, 「흐름」에 한 줄, 「상태 생애주기」의 옛 단락 삭제, 줄기·기다림 칸, 새 `## 시작 조건` | 1 |
| `plugin/skills/start/SKILL.md` | 4번의 셋째 문장 바꾸기(첫 두 문장은 그대로) | 1 |
| `plugin/skills/mediator/SKILL.md` | 시작 조건 줄(52줄) | 1 |
| `plugin/skills/mediator/SKILL.md` | 승인 때 묻는 줄(51·112줄), 줄기 정하기, `{읽을 문서}`·`source_branch`(60·64줄), 동시 진행 근거(80줄) | 2 |
| `plugin/skills/git/SKILL.md` | 「선행 스테이지가 아직 머지되지 않았을 때」(63~65줄) | 2 |
| `plugin/templates/stage-template.md` | 입력 첫 줄(21줄), 다음 단계(77줄) | 2 |
| `README.md` | 79줄 | 2 |
| `tests/plugin-files.test.sh` | 219줄 삭제, `stage-dependency` 블록 | 1~2 |

---

### Task 1: `stage`에 시작 조건을 정의한다

**Files:**
- Modify: `plugin/skills/stage/SKILL.md:3, 23-30, 47, 49` 그리고 「STATUS 표」 절 끝(65줄) 뒤에 새 절
- Modify: `plugin/skills/start/SKILL.md:17`, `plugin/skills/mediator/SKILL.md:52` (옛 절 이름을 가리키므로 같은 커밋에서 고친다. 안 고치면 `xref` 검사가 실패한다)
- Test: `tests/plugin-files.test.sh:219`

**Interfaces:**
- Produces: `stage`의 절 `## 시작 조건`과 그 안의 굵은 머리 `**선행 스테이지:**`, `**계획 승인:**`, `**줄기를 넘는 의존:**`, `**리뷰 게이트 예외:**`, `**줄기 정하기:**`, `**찾는 순서:**`. Task 2는 `waypoint:stage`의 「시작 조건」, `waypoint:stage`의 「줄기 정하기」로 가리킨다(`xref` 검사는 `## 이름`이나 `**이름`으로 시작하는 줄을 찾는다).

- [ ] **Step 1: 실패하는 테스트를 쓴다**

`tests/plugin-files.test.sh` 219줄 `has review-fixes "$ST" 'R-1)의 결과가 승인된 뒤에 시작한다'`를 지우고 그 자리에 블록을 넣는다.

```sh
# >>> stage-dependency (2026-12-01 설계) >>>
# stage-dependency: stage 스킬의 「시작 조건」 한 곳에 줄기 기준 시작 조건이 있다(설계 5.1~5.6절).
for want in '## 시작 조건' 'core-rules의 「앞 스테이지」' '**선행 스테이지:**' '「본줄기」' '본줄기에서 가장 가까운 위 줄' \
  '**계획 승인:**' '**줄기를 넘는 의존:**' '`<ID> 계획`' '`오너 할 일 · 2-10 계획`' '그 줄이 시작될 때까지 지우지 않는다' \
  '표에 없는 ID' '**리뷰 게이트 예외:**' '같은 줄기이거나 본줄기인 줄의 결과가 모두 승인된 뒤에 시작한다' \
  '위쪽의 모든 `🔍` 줄' '리뷰 게이트 줄을 먼저 더한다' '**줄기 정하기:**' '기본값으로 쓰지 않는다' \
  '기존 줄기(본줄기 포함)만' '**찾는 순서:**'; do
  has stage-dependency "$ST" "$want"
done
grep -qF 'Operations의 첫 스테이지는' "$ST" && fail stage-dependency "옛 리뷰 게이트 예외(Operations의 첫 스테이지)가 남아 있음"
grep -rqF '다음 스테이지로 넘어가는 조건' "$P/skills" "$P/templates" README.md && fail stage-dependency "옛 이름 「다음 스테이지로 넘어가는 조건」이 남아 있음"
# stage-dependency-format: 형식 검사(status-check.sh)가 「기다림」의 `<ID> 계획`을 받아들인다(설계 3절: 훅을 고치지 않는다).
SD=$(mktemp -d)
sed -e 's/{Project Name}/x/' -e 's/^| 1-2 | Domain Model | PENDING | | | | |$/| 1-2 | Domain Model | PENDING | | | 오너 할 일 · 1-1 계획 | |/' \
  "$P/templates/STATUS.template.md" > "$SD/STATUS.md"
printf '%s\n' '- [ ] 도메인 자료 전달 (막음: 1-2)' >> "$SD/STATUS.md"
grep -qF '오너 할 일 · 1-1 계획' "$SD/STATUS.md" || fail stage-dependency-format "시험용 STATUS를 만들지 못함(테스트 오류)"
: > "$SD/ids"
out=$(sh "$SC" "$SD/STATUS.md" "$SD/ids" 2>&1) || fail stage-dependency-format "$out"
rm -rf "$SD"
# <<< stage-dependency <<<
```

- [ ] **Step 2: 실패를 확인한다**

Run: `sh tests/plugin-files.test.sh`
Expected: `FAIL stage-dependency` 줄이 여럿 나오고(`## 시작 조건` 없음, 옛 단락 남음, 옛 이름 남음), `stage-dependency-format`은 통과한다. 형식 검사가 실패하면 설계 3절의 가정이 틀린 것이므로 멈추고 오너에게 알린다.

- [ ] **Step 3: `stage/SKILL.md`를 고친다**

- 3줄 description: `waypoint 스테이지 문서를 쓰거나 고칠 때, 스테이지 상태를 바꿀 때, 시작할 수 있는 스테이지를 판단할 때, 사람의 게이트 답을 기록할 때 사용한다. 상태 생애주기, STATUS 표, 시작 조건(줄기), 비가역 게이트, 승인 결과 기록, 진행 기록, 외부 사실 표기, 문서 깊이.`
- 「흐름」 목록 끝에 한 줄: `- \`PENDING\`에서 시작할 수 있는지는 아래 「시작 조건」을 따른다.`
- 30줄(「다음 스테이지로 넘어가는 조건」 단락)을 지운다.
- 47줄 줄기 칸: `카드를 가로로 묶는 기준이고, 스테이지가 기다리는 순서도 정한다(예: \`Yawn\`, \`공 물리\`, \`출시\`). 같은 줄기의 줄은 위에서 아래로 서로 기다린다. 빈 칸은 본줄기다(「시작 조건」). 철자가 다르면 다른 줄기가 되어 서로 기다리지 않으므로 같은 줄기는 같은 철자로 쓴다. 줄기는 「시작 조건」의 「줄기 정하기」대로 정한다.`
- 49줄 기다림 칸 끝에 덧붙인다: `\`PENDING\` 줄이 다른 줄기 스테이지의 계획 승인을 기다리면 \`<ID> 계획\`을 쓴다(「시작 조건」의 「줄기를 넘는 의존」). 값이 여럿이면 \` · \`로 잇는다.`
- 「STATUS 표」 절 끝(「누가 언제 고치는가」 단락 뒤)에 새 절을 넣는다. 문장은 설계 5.1~5.6절을 옮긴 것이고, 아래 문장을 그대로 쓴다.

```markdown
## 시작 조건

`PENDING` 줄은 다음을 모두 만족할 때 시작할 수 있다. core-rules의 「앞 스테이지」는 아래의 선행 스테이지를 뜻한다.

1. 선행 스테이지가 없거나, 선행 스테이지의 계획이 승인되었다.
2. 「기다림」에 있는 `<ID> 계획` 항목마다 그 ID의 계획이 승인되었다(아래 「줄기를 넘는 의존」).
3. 단계 3(Operations)의 줄이면 아래 「리뷰 게이트 예외」를 만족한다.

이 조건은 시작해도 되는지만 정한다. 실제로 시작할지는 오너의 지시, 중재자의 제안과 「동시 진행 조절」(`waypoint:mediator`)을 따른다.

**선행 스테이지:** 어떤 줄의 선행 스테이지는 표에서 그 줄보다 위에 있는 줄 가운데, 같은 줄기에서 가장 가까운 줄이다.
- 「줄기」가 빈 줄들은 「본줄기」라는 하나의 줄기로 본다. 그래서 줄기를 쓰지 않는 레포에서는 선행 스테이지가 바로 위 줄이다.
- 줄기의 첫 줄(위쪽에 같은 줄기의 줄이 없는 줄)은 본줄기에서 가장 가까운 위 줄을 선행 스테이지로 둔다. 그래서 새 앱의 첫 스테이지도 Inception(1-x)보다 먼저 시작하지 않는다. 그런 줄도 없으면 선행 스테이지가 없다.
- 「위」는 표의 줄 순서다. 줄은 ID 순서로 두므로(「STATUS 표」) R-x 줄은 2-x와 3-x 사이에 있고, 새 2-x 줄은 R-x 줄 위에 들어간다.

**계획 승인:** 어떤 줄의 「지금」이 `구현: `이나 `결과 검토: `로 시작하거나, 상태가 `HUMAN_APPROVED`나 `MERGED`이면 그 줄의 계획이 승인된 것이다(스테이지 문서의 「승인 결과」에 계획 승인이 기록된 상태). 결과 승인이나 머지를 기다리지 않는다.
- `DEFERRED` 줄도 「지금」의 머리말로 판단한다. 계획 단계에서 보류된 줄(`계획: `·`계획 검토: ` 머리말)은 그 줄을 선행 스테이지로 두는 줄을 막고, 다른 줄은 막지 않는다.
- `PENDING` 줄은 계획이 승인되지 않은 것이다.

**줄기를 넘는 의존:** 어떤 스테이지가 다른 줄기에 있는, 계획이 아직 승인되지 않은 스테이지에 기대면 그 `PENDING` 줄의 「기다림」에 `<ID> 계획`을 적는다(예: `2-10 계획`). 여러 개이거나 다른 값과 함께 쓰면 ` · `로 잇는다(예: `오너 할 일 · 2-10 계획`).
- 적는 쪽은 그 줄을 더하는 쪽(오너의 지시를 받은 세션, 중재자, 자동 진행 모드)이다. 줄을 더하면서 줄기를 정할 때 함께 판단한다. 이미 계획이 승인된 스테이지에 기대면 적지 않는다.
- 그 ID의 계획이 승인되면 이 항목은 채워진 것으로 본다. 항목이 남아 있어도 시작을 막지 않는다. 그래서 시작 전까지는 보드 카드에 `2-10 계획`이 보일 수 있다. 카드가 「대기」 열에 있으면 아직 시작되지 않았다는 뜻으로 읽는다.
- 이 항목은 그 줄이 시작될 때까지 지우지 않는다. 시작할 때 읽을 문서와 브랜치를 찾는 유일한 기록이기 때문이다. 그 줄을 `IN_PROGRESS`로 바꾸는 쪽이 「기다림」을 새로 쓰면서 지운다. 중재자는 작업 세션의 첫 보고(`기다림: -`)대로 고치고, STATUS를 직접 고치는 세션은 시작할 때 직접 지운다. 의존 관계는 스테이지 문서의 「입력 (Inputs)」에 남긴다.
- 표에 없는 ID가 적혀 있으면 그 줄은 시작하지 않는다. 시작할 스테이지를 고르다 이런 줄을 발견한 쪽은 오너에게 알린다.
- `오너 할 일`, `오너 판정` 같은 다른 「기다림」 값은 시작 조건이 아니다.
- 보드 동기화는 「기다림」이 정확히 `오너 할 일`일 때만 그 스테이지를 막는 오너 할 일들을 넓혀 보여 준다. `오너 할 일 · 2-10 계획`처럼 함께 쓰면 카드에 적힌 그대로 보인다. 형식 검사(pre-commit)는 이 표기를 확인하지 않는다.

**리뷰 게이트 예외:** 단계 3의 모든 줄은, 표에서 그 줄보다 위에 있는 리뷰 게이트(`🔍`) 줄 가운데 같은 줄기이거나 본줄기인 줄의 결과가 모두 승인된 뒤에 시작한다(core-rules의 독립 코드 리뷰 게이트 규칙). 결과 승인은 상태가 `HUMAN_APPROVED`나 `MERGED`인 것이다.
- 그런 `🔍` 줄이 하나도 없으면, 위쪽의 모든 `🔍` 줄의 결과가 승인된 뒤에 시작한다.
- 위쪽에 `🔍` 줄이 아예 없으면, 단계 3의 줄을 시작하기 전에 리뷰 게이트 줄을 먼저 더한다(`waypoint:review-gate`).
- 그래서 다른 줄기의 리뷰 게이트(예: `공 물리` 코드만 리뷰하는 R-2)를 나중에 더해도, 그 줄기가 아닌 3-x 줄은 막히지 않는다. 본줄기에 리뷰 게이트를 더하면 시작하지 않은 3-x 줄이 모두 그 결과를 기다린다.
- `🔍` 줄 자신의 시작은 다른 줄과 같이 위 조건으로 판단한다. 리뷰 게이트가 특정 스테이지의 코드를 기다려야 하면 「기다림」에 `<ID> 계획`을 적거나 보류해 둔다.

**줄기 정하기:** 새 줄기를 만드는 것은 「이 스테이지는 다른 줄기를 기다리지 않는다」고 판단하는 것과 같다.
- 중재자와, 중재자 없이 일하는 세션은 오너의 지시로 줄을 더할 때 기존 줄기를 쓰거나 새 줄기를 만들 수 있다. 새 줄기를 만들면 오너에게 보고하면서, 그 줄이 어느 줄을 선행 스테이지로 두게 되는지 한 줄로 적는다.
- 자동 진행 모드는 새 줄기를 만들지 않고 기존 줄기(본줄기 포함)만 쓴다.
- 어느 줄기인지 확실하지 않으면, 그 스테이지가 기댈 가능성이 있는 스테이지와 같은 줄기를 쓴다. 줄기를 쓰는 레포에서 빈 칸(본줄기)은 본줄기의 가장 가까운 줄(예: app-factory의 1-3)만 기다리게 되어 가장 덜 안전하므로 기본값으로 쓰지 않는다. 줄기를 쓰지 않는 레포에서는 비운다.
- 보기 편하라고 줄기를 바꾸면 시작 조건도 함께 바뀐다. 줄기를 바꿀 때는 그 줄과, 옛 줄기와 새 줄기에서 그 아래에 있는 줄의 선행 스테이지가 어떻게 달라지는지 확인한다.

**찾는 순서:** 시작할 수 있는 줄은 다음 순서로 찾는다.
1. `PENDING` 줄마다 표를 위로 올라가며 같은 줄기의 가장 가까운 줄을 찾고, 없으면 본줄기의 가장 가까운 줄을 찾는다. 찾은 줄이 선행 스테이지다.
2. 선행 스테이지의 「지금」 머리말과 상태로 계획 승인을 판정한다.
3. 「기다림」의 `<ID> 계획`마다 그 ID의 줄을 찾아 같은 판정을 한다.
4. 단계 3의 줄이면 위쪽의 `🔍` 줄을 「리뷰 게이트 예외」대로 확인한다.

예: app-factory에서 `Yawn` 줄기에 새 줄 2-17을 더하면, 2-17은 2-16의 계획 승인만 기다리고 `공 물리` 줄기의 2-15는 기다리지 않는다.
```

- [ ] **Step 4: 옛 절 이름을 가리키는 두 곳을 고친다**

- `start/SKILL.md` 17줄: 첫 두 문장은 글자 그대로 두고, 셋째 문장 「앞 스테이지의 계획이 승인되었는지 확인한다(`waypoint:stage`의 「다음 스테이지로 넘어가는 조건」).」를 다음으로 바꾼다: `그 스테이지가 \`waypoint:stage\`의 「시작 조건」을 만족하는지 확인한다. 만족하지 않으면 무엇이 막는지 알리고, 시작 조건을 만족하는 \`PENDING\` 가운데 ID가 가장 앞선 스테이지를 제안한다.`
- `mediator/SKILL.md` 52줄: `- \`waypoint:stage\`의 「시작 조건」을 만족하는 스테이지만 시작한다.`

- [ ] **Step 5: 통과를 확인한다**

Run: `sh tests/plugin-files.test.sh`
Expected: `all passed`. 특히 `framework-split`(대조표 문장), `xref`(새 절 이름), `stage-states`, `flow-scope`(「중재자가 있으면」 같은 조건 금지)가 통과해야 한다.

- [ ] **Step 6: 커밋하고 push한다**

```bash
git add plugin/skills/stage/SKILL.md plugin/skills/start/SKILL.md plugin/skills/mediator/SKILL.md tests/plugin-files.test.sh
git commit -m "feat(plugin): 스테이지 시작 조건을 같은 줄기의 선행 스테이지 기준으로 정의"
git push -u origin feat/stage-dependency
```

---

### Task 2: 다른 파일이 선행 스테이지를 따르게 한다

**Files:**
- Modify: `plugin/skills/mediator/SKILL.md:51, 60, 64, 80, 112`과 「작업 세션 시작」의 시작 조건 목록
- Modify: `plugin/skills/git/SKILL.md:63-65`
- Modify: `plugin/templates/stage-template.md:21, 77`
- Modify: `README.md:79`
- Test: `tests/plugin-files.test.sh`의 `stage-dependency` 블록

**Interfaces:**
- Consumes: Task 1의 `waypoint:stage`의 「시작 조건」, 「줄기 정하기」
- Produces: `git`의 굵은 머리 `**선행 스테이지가 아직 머지되지 않았을 때:**`(`mediator`의 `source_branch` 줄이 가리킨다)

- [ ] **Step 1: 실패하는 테스트를 더한다**

`# <<< stage-dependency <<<` 줄 바로 위에 넣는다.

```sh
# stage-dependency-links: 다른 파일은 stage의 「시작 조건」을 가리키고 선행 스테이지 기준으로 말한다(설계 5.8절).
# 이 자리에서는 $M 이 아직 mediator 경로가 아니므로(commit-msg 검사의 임시 파일) 따로 둔다.
SDM="$P/skills/mediator/SKILL.md"
has stage-dependency-links "$S0" '그 스테이지가 `waypoint:stage`의 「시작 조건」을 만족하는지 확인한다'
for want in '`waypoint:stage`의 「시작 조건」을 만족하는 스테이지만 시작한다' '`waypoint:stage`의 「줄기 정하기」' \
  '이 줄을 선행 스테이지로 두는 줄' '선행 스테이지도 함께 적는다' '`waypoint:git`의 「선행 스테이지가 아직 머지되지 않았을 때」'; do
  has stage-dependency-links "$SDM" "$want"
done
grep -qF '다음 스테이지를 시작할지' "$SDM" && fail stage-dependency-links "mediator에 「다음 스테이지를 시작할지」가 남아 있음"
has stage-dependency-links "$G" '**선행 스테이지가 아직 머지되지 않았을 때:**'
has stage-dependency-links "$P/templates/stage-template.md" '이 스테이지를 선행으로 두는 스테이지를 시작할 수 있다'
has stage-dependency-links "$P/templates/stage-template.md" '선행 스테이지 문서'
grep -qF 'XX-next-stage.md' "$P/templates/stage-template.md" && fail stage-dependency-links "stage-template에 XX-next-stage.md 가 남아 있음"
has stage-dependency-links README.md '`<ID> 계획`'
# 「앞 스테이지」는 core-rules의 원문과 stage의 연결 문장에만 남는다.
hits=$(grep -rnF '앞 스테이지' "$P/skills" "$P/templates" README.md | grep -vF 'core-rules의 「앞 스테이지」')
[ -z "$hits" ] || fail stage-dependency-links "「앞 스테이지」가 남아 있음: $hits"
```

- [ ] **Step 2: 실패를 확인한다**

Run: `sh tests/plugin-files.test.sh`
Expected: `FAIL stage-dependency-links` 줄이 여럿 나온다(mediator 60·64줄, git 63~65줄, README 79줄의 「앞 스테이지」 등).

- [ ] **Step 3: `mediator/SKILL.md`를 고친다**

- 51줄: `- 검토 요청을 올릴 때, 이 승인으로 시작할 수 있게 되는 줄(이 줄을 선행 스테이지로 두는 줄, 「기다림」에 이 ID의 \`<ID> 계획\`이 있는 줄)을 시작할지 함께 묻는다(예: 「승인하시면 2-17도 시작할까요?」). 오너가 한 번 답하면 승인과 시작을 함께 처리한다.`
- Task 1에서 고친 52줄 뒤에 한 줄: `- 오너의 지시로 STATUS에 줄을 더할 때는 \`waypoint:stage\`의 「줄기 정하기」대로 줄기를 정한다. 새 줄기를 만들면 그 절대로 오너에게 보고한다.`
- 60줄 `prompt`의 `{읽을 문서}`: `PRD, 선행 스테이지 문서, 「기다림」의 \`<ID> 계획\`이 가리키는 스테이지 문서, 관련 DECISIONS 항목과 그 밖에 기대는 스테이지 문서, 쌓았다면 그 브랜치`
- 64줄 `source_branch`: `기존 PR을 이어받으면 그 PR의 브랜치(\`waypoint:worker\`의 「첫 턴」 이어받기), 선행 스테이지나 「기다림」의 \`<ID> 계획\`이 가리키는 스테이지의 코드가 필요하면 그 브랜치(\`waypoint:git\`의 「선행 스테이지가 아직 머지되지 않았을 때」), 아니면 생략한다.`
- 80줄 끝 문장: `시작을 제안할 때 독립이라고 판단한 근거를 한 줄로 적고, 선행 스테이지도 함께 적는다(예: \`2-17: 선행 2-16(계획 승인), 2-15와 겹치는 파일 없음\`).`
- 112줄: 「다음 스테이지를 시작할지를 덧붙인다」를 `이 승인으로 시작할 수 있게 되는 줄을 시작할지(위 「작업 세션 시작」)를 덧붙인다`로 바꾼다. 문장의 나머지(설계 스테이지, 머지 안내)는 그대로 둔다.

- [ ] **Step 4: `git/SKILL.md` 63~65줄을 바꾼다**

```markdown
**선행 스테이지가 아직 머지되지 않았을 때:** 스테이지는 선행 스테이지(`waypoint:stage`의 「시작 조건」)의 계획 승인 뒤에 시작할 수 있지만, 승인된 계획 문서는 선행 스테이지의 브랜치에만 있다. 「기다림」의 `<ID> 계획`이 가리키는 스테이지도 같다.
- 그 스테이지의 코드가 필요하면 그 브랜치 위에 새 브랜치를 쌓는다(stacked PR). 그 PR이 머지되면 새 브랜치를 기본 브랜치에 rebase한다(위 「브랜치 규칙」).
- 문서만 필요하면 기본 브랜치에서 새 브랜치를 시작하고, 그 문서는 `git show origin/<그 브랜치>:<경로>`로 읽는다.
```

- [ ] **Step 5: `stage-template.md`와 README를 고친다**

- `stage-template.md` 21줄: `- 선행 스테이지 문서: \`../XX-phase/XX-stage.md\` (다른 줄기의 스테이지에 기대면 그 문서도 적는다)`
- `stage-template.md` 77줄: `계획이 승인되면 이 스테이지를 선행으로 두는 스테이지를 시작할 수 있다(\`waypoint:stage\`의 「시작 조건」). STATUS를 고치는 방법은 \`waypoint:stage\`의 「STATUS 표」를 따른다.`
- README 79줄: `같은 줄기(STATUS의 「줄기」 칸, 빈 칸은 본줄기)에서 바로 위에 있는 스테이지의 **계획**이 승인되면 그 아래 스테이지를 시작할 수 있다. 결과 승인이나 머지를 기다리지 않고, 줄기가 다른 스테이지끼리는 서로 기다리지 않는다. 줄기를 넘어 기다려야 하면 「기다림」 칸에 \`<ID> 계획\`을 적는다. 단, 리뷰 게이트(🔍)의 결과가 승인되기 전에는 Operations를 시작하지 않는다. 자세한 조건은 \`waypoint:stage\`의 「시작 조건」에 있다.`

- [ ] **Step 6: 전체 검사를 돌린다**

Run: `for t in tests/*.test.sh; do sh "$t" </dev/null || echo "FAILED: $t"; done; claude plugin validate . && claude plugin validate plugin`
Expected: 테스트 9개 모두 `all passed`, `FAILED:` 줄 없음, validate 두 번 모두 `✔ Validation passed`(기준 상태와 같은 경고만).

- [ ] **Step 7: 커밋하고 push한다**

```bash
git add plugin/skills/mediator/SKILL.md plugin/skills/git/SKILL.md plugin/templates/stage-template.md README.md tests/plugin-files.test.sh
git commit -m "feat(plugin): 중재자·git·스테이지 템플릿이 선행 스테이지 기준을 따르게 함"
git push -u origin feat/stage-dependency
```

---

### Task 3: 새로 읽는 사람의 판정 시험

문자열 검사는 문장이 있는지만 보므로, 이 대화를 모르는 서브에이전트에게 새 규칙만 주고 판정하게 한다.

**Files:** 없음(판정이 어긋나면 `plugin/skills/stage/SKILL.md`를 고친다)

- [ ] **Step 1: 서브에이전트를 띄운다**

`Agent`(general-purpose, 읽기만). 지시: `plugin/skills/stage/SKILL.md`의 「STATUS 표」와 「시작 조건」 절만 읽고, 아래 표의 각 경우에 선행 스테이지와 「시작할 수 있음/없음」과 이유 한 줄을 답하라. 레포 STATUS는 메인 체크아웃의 `docs/waypoint/STATUS.md`(app-factory, forin, shadow, duty, tokens-are-running-out)를 읽기만 한다. 설계 문서와 이 계획은 주지 않는다.

- [ ] **Step 2: 기대 답과 대조한다**

| 경우 | 기대 선행 | 기대 판정 |
|---|---|---|
| app-factory 2-7(실제 표) | 1-3 | 선행이 계획 승인됨(이미 시작한 줄이므로 정당한 시작) |
| app-factory 2-15(실제 표) | 1-3 | 선행이 계획 승인됨 |
| app-factory 2-16(실제 표) | 2-14 | 선행이 계획 승인됨 |
| app-factory R-1(실제 표) | 1-3 | 선행이 계획 승인됨(보류는 오너 결정) |
| app-factory 3-1(실제 표) | R-1 | 없음: R-1(`출시`)의 결과가 승인되지 않음 |
| app-factory 3-2(실제 표) | 3-1 | 없음: 3-1이 `PENDING` |
| app-factory에 `| 2-17 | 새 Yawn 스테이지 | PENDING | Yawn | | | |`를 2-16 아래에 더한 경우 | 2-16 | 있음 |
| 위 2-17의 줄기가 `공 물리`인 경우 | 2-15 | 없음: 2-15가 `계획:` |
| 위 2-17(`Yawn`)의 「기다림」이 `2-15 계획`인 경우 | 2-16 | 없음: 2-15의 계획이 승인되지 않음 |
| 위 2-17(`Yawn`)의 「기다림」이 `9-9 계획`인 경우 | 2-16 | 없음: 표에 없는 ID, 오너에게 알림 |
| 위 2-17의 줄기가 `물 마시기`인 경우 | 2-6 | 없음: 2-6이 계획 단계에서 보류됨 |
| forin 3-2(실제 표) | 3-1 | 있음: 3-1 `구현:`, R-1·R-2(본줄기) 머지됨 |
| forin에 `| R-3 | 콘텐츠 리뷰 🔍 | PENDING | 콘텐츠 | | | |`를 R-2 아래에 더한 경우의 3-2 | 3-1 | 있음: R-3은 다른 줄기 |
| shadow 1-2(실제 표) | 1-1 | 없음: 1-1이 `계획 검토:` |
| shadow 3-1(실제 표) | 2-4 | 없음: 2-4가 `PENDING`. 또 `🔍` 줄이 없어 리뷰 게이트 줄을 먼저 더해야 함 |
| 줄기를 모두 비운 표 `1-1 MERGED / 2-1 IN_PROGRESS 구현: / 2-2 PENDING / 2-3 PENDING`의 2-2, 2-3 | 2-1, 2-2 | 2-2 있음, 2-3 없음 |

- [ ] **Step 3: 어긋난 판정을 고친다**

어긋난 경우마다, 서브에이전트가 근거로 든 문장을 보고 `stage`의 그 문장을 고친다. 고쳤으면 Task 2 Step 6의 전체 검사를 다시 돌리고 `fix(plugin): 시작 조건 문장 명확화` 한 줄로 커밋·push한다. 어긋난 것이 없으면 커밋하지 않는다.

---

### Task 4: PR을 연다

- [ ] **Step 1: PR #8 상태를 다시 확인한다**

Run: `gh pr view 8 --repo bingoring/waypoint --json state,mergedAt`

- [ ] **Step 2a: #8이 머지되었으면**

`git fetch origin && git rebase origin/master`로 맞추고(충돌은 rebase 중에 푼다), 설계 5.7절을 이 브랜치에 넣는다.
- `plugin/skills/auto/SKILL.md` 「한 바퀴」 3번의 「앞 스테이지의 계획이 승인되었다(`waypoint:stage`의 「상태 생애주기」)」 → `\`waypoint:stage\`의 「시작 조건」을 만족한다`
- 같은 파일 「새 스테이지」의 「기록」: 「(「줄기」는 해당 앱이나 영역)」 → `(「줄기」는 기존 줄기 가운데 그 스테이지가 기대는 앱이나 영역의 줄기다. 줄기를 쓰지 않는 레포에서는 비운다. 새 줄기는 만들지 않는다)`, 그리고 `새 스테이지가 다른 줄기에 있는, 계획이 아직 승인되지 않은 스테이지에 기대면 「기다림」에 \`<ID> 계획\`을 적는다(\`waypoint:stage\`의 「줄기를 넘는 의존」).`를 덧붙인다. 「줄기를 넘는 의존」은 굵은 머리라 `xref`가 받는다.
- `plugin/templates/design-reviewer-brief-template.md`의 「앞 스테이지 문서」 → 「선행 스테이지 문서」(`stage-dependency-links`의 「앞 스테이지」 검사).
- 같은 auto 파일 「대기열에 올리는 방법」 1번의 「그 스테이지 줄의 「기다림」을 `오너 할 일`로 바꿔」 → 「기다림」에 `<ID> 계획`이 있으면 지우지 않고 ` · `로 이어 `오너 할 일 · <ID> 계획`으로 쓰고, 오너가 답하면 `오너 할 일`만 지운다(설계 5.4절 「시작될 때까지 지우지 않는다」. 독립 리뷰 I1).
- 테스트의 `stage-dependency-auto`(auto 스킬이 있을 때만 도는 조건부 검사)가 위 변경을 확인한다.
- 전체 검사를 돌리고 `feat(plugin): 자동 진행 모드가 줄기 기준 시작 조건을 따르게 함`으로 커밋한 뒤 `git push --force-with-lease -u origin feat/stage-dependency`.

- [ ] **Step 2b: #8이 열려 있으면**

auto 스킬은 고치지 않는다. PR 본문 「PR #8과의 관계」에 나중에 머지되는 쪽이 할 일을 적는다: 위 2a의 네 변경, 그리고 #8이 나중이면 rebase 뒤 `stage-dependency-links`(「앞 스테이지」)와 `stage-dependency-auto`가 실패하므로 그때 고친다는 것.

- [ ] **Step 3: PR을 연다**

`gh pr create --repo bingoring/waypoint --base master --head feat/stage-dependency --title "feat(plugin): 스테이지 시작 조건을 줄기 기준으로"`. 본문: 요약, 바뀐 파일, 설계 8절에서 정한 것(위 1~8), PR #8과의 관계, Task 3 판정 시험 결과, 테스트 명령과 결과. 트레일러와 「Generated with」 줄은 넣지 않는다. 머지는 오너가 정한다.
