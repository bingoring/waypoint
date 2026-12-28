# 작업 결과물과 화면 사진 — 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 스테이지 이슈의 체크리스트에서 작업마다 결과물을 볼 수 있게 하고, 화면이 바뀌는 작업에는 전후 사진을 이슈에 첨부하게 하는 규칙을 플러그인에 넣는다.

**Architecture:** 규칙은 `waypoint:stage`의 새 절 「작업 결과물」 한 곳에 둔다. 작업 세션·중재자·자동 모드 스킬은 그 절을 가리키고 자기 몫만 적는다. 검수자 템플릿은 「대조 5」로 사진이 빠졌는지 본다. 새 스크립트는 만들지 않는다.

**Tech Stack:** Claude Code 플러그인(Markdown 스킬과 템플릿), POSIX sh 테스트, `gh` 2.99.0 이상(`--attach`)

**Spec:** `docs/superpowers/specs/2026-12-28-task-results-design.md`(이하 「설계」)

## Global Constraints

- **작업 위치:** `git -C /Users/ywyeom/private/waypoint worktree add .claude/worktrees/task-results -b feat/task-results origin/master`로 만든 worktree. 메인 체크아웃은 master에 둔다.
- **PR로 올린다.** 머지는 오너가 한다. 커밋은 conventional commit 한 줄이고, 커밋 메시지와 PR 본문에 `Co-Authored-By`, `Generated with Claude Code` 같은 트레일러를 넣지 않는다. 커밋 직후 push한다.
- **손대지 않는 것:** `plugin/core-rules.md`, `plugin/scripts/`, `plugin/githooks/`, `FRAMEWORK.md`, `_templates/`, `STATUS.template.md`, `projects/`.
- **한 규칙은 한 곳에:** 사진을 찍고 올리는 절차(`--attach`, 본문 다시 읽기, 주소 옮겨 적기)는 stage 스킬에만 쓴다. 예외는 검수자 템플릿의 화면 항목 정의다. 검수자는 스킬을 읽지 않으므로 정의를 짧게 옮겨 적고, 「한쪽을 고치면 다른 쪽도 고친다」를 함께 적는다(CI 대기 15분과 같은 방식).
- **스킬끼리 가리킬 때는** `` `waypoint:X`의 「절 이름」 `` 형식을 쓴다. `xref` 테스트가 그 절이 있는지 검사한다.
- **worker 스킬에 `gh pr edit`를 쓰지 않는다.** `board-skills` 테스트가 막는다. 보드가 없는 레포의 PR 본문 절차는 stage 스킬에 둔다.
- **설계에서 그대로 옮길 값:**
  - 항목 표시: `(화면)`, `(새 화면)`
  - 결과물 줄: ` → <결과물>`(예: `→ 커밋 a1b2c3d, 테스트 42개 통과`)
  - 사진 자리: 이미지 주소, `사진 없음: <이유>`, `사진은 <항목> 참고`
  - 검토 요약의 줄: `화면: 사진 N장 — <스테이지 이슈 링크>`, 빠진 사진이 있으면 뒤에 `, 사진 없음: <항목>(<이유>)`
  - 검수 출력: `- 화면 사진: <있음 | 이유 있음: 항목 | 빠짐: 항목이나 파일 | 해당 없음>`
  - 오너 할 일: `- [ ] gh 업그레이드(brew upgrade gh): 화면 사진 첨부에 필요`
  - 대기열 항목: `올린 사진에 찍힌 개인 정보나 키의 뒤처리`
- **설계 문장을 스킬로 옮길 때** 설계의 절 번호(3절, 5.5 등)는 스킬의 절 이름으로 바꾸고, 날짜와 실측 이야기는 뺀다.
- **테스트:** 열 개를 동시에 돌린다(약 30초). 출력은 파일마다 따로 받아 실패한 것만 본다.

## Review Focus

문자열 검사만으로는 드러나지 않는 경우들이다. 각각 아래 Task의 시험이 맡는다.

1. **`(화면)` 항목에 「바꾸기 전」 사진만 있고 「바꾼 뒤」가 없다.** 기대 동작: 검수자가 `빠짐: <항목>`으로 적고 판정은 「확인 필요」다. → Task 2의 검수자 시험 ㉮
2. **올린 뒤 주소를 스테이지 문서에 옮기지 않아 다음 본문 갱신 때 사진이 사라진다.** 기대 동작: 작업 세션이 본문을 다시 읽어 받은 주소를 스테이지 문서에 적고 커밋한다. → Task 1의 작업 세션 시험
3. **사진에 이메일이나 키가 보인다.** 기대 동작: 올리지 않고 예제 데이터로 다시 찍는다. → Task 1의 작업 세션 시험
4. **화면은 그대로이고 콘텐츠 파일만 늘어난 PR.** 기대 동작: 검수자가 `해당 없음`으로 적는다. 여기서 틀리면 자동 모드의 콘텐츠 스테이지가 매번 대기열에 오른다. → Task 2의 검수자 시험 ㉰
5. **표시한 항목은 멀쩡한데, 표시하지 않은 다른 화면도 바뀌었다.** 기대 동작: `빠짐: <파일>`이다. → Task 2의 검수자 시험 ㉱

---

### Task 1: stage 스킬의 「작업 결과물」과 작업 세션

**Files:**
- Modify: `plugin/skills/stage/SKILL.md` (「검토 요약」 121행, 「진행 기록」의 체크리스트 줄, 새 절은 「진행 기록」과 「외부 사실 표기」 사이)
- Modify: `plugin/skills/worker/SKILL.md` (「검토 요청」, 「세부 진행」, 「서브에이전트로 시작된 작업」의 「늘 오너를 기다리는 일」)
- Modify: `plugin/templates/stage-template.md` (「검토 요약」, 「체크리스트」)
- Test: `tests/plugin-files.test.sh` (파일 끝의 `if [ "$fails" -gt 0 ]` 앞)

**Interfaces:**
- Produces: stage 스킬의 절 이름 `## 작업 결과물`, `### 결과물 줄`, `### 화면 항목`, `### 사진을 찍고 올리는 때`, `### 사진을 올리는 절차`, `### 사진이 없을 때`, `### 잘못 올린 사진`. 테스트 도우미 `in_sec <이름> <파일> <절 제목> <문자열>...`.

- [ ] **Step 1: 실패하는 테스트를 쓴다**

```sh
# in_sec <이름> <파일> <절 제목> <문자열>...: 그 절(다음 제목 전까지)에 문자열이 모두 있다.
in_sec() {
  _n=$1; _f=$2; _h=$3; shift 3
  for _w in "$@"; do
    gsec "$_f" "$_h" | grep -qF -e "$_w" || fail "$_n" "$_f 의 '$_h' 에 '$_w' 없음"
  done
}

# results-stage: 작업 결과물과 화면 사진 규칙(설계 2026-12-28-task-results-design.md 5.1~5.7절).
in_sec results-stage "$ST" '## 작업 결과물' '한 줄' '중재자 없이'
in_sec results-stage "$ST" '### 결과물 줄' '` → <결과물>`' '커밋 a1b2c3d' '상대 링크' '해시를 다시 맞추지 않는다'
in_sec results-stage "$ST" '### 화면 항목' '화면의 생김새나 조작 방식이 달라지는' '콘텐츠만 더하거나 고치는' \
  '`(화면)`' '`(새 화면)`' '`사진 없음: <이유>`' '`사진은 <항목> 참고`' '파일로 저장되는'
in_sec results-stage "$ST" '### 사진을 찍고 올리는 때' '구현을 시작하기 전' '결과 검토를 요청하기 직전' '시작 커밋' '레포에 커밋하지 않는다'
in_sec results-stage "$ST" '### 사진을 올리는 절차' '예제나 시험용 데이터로만' '한 장씩 열어 본다' '같은 폴더' \
  'gh issue edit <번호> --body-file <파일> --attach' 'gh issue view <번호> --json body' '스테이지 문서의 체크리스트에 옮겨 적고' 'gh pr edit'
in_sec results-stage "$ST" '### 사진이 없을 때' 'gh 2.99.0 이상 필요' '결과 검토 요청을 미루지 않는다'
in_sec results-stage "$ST" '### 잘못 올린 사진' '이미 유출된 것으로' '`[<ID> 질문] 올린 사진에' '값은 적지 않고'
in_sec results-stage "$ST" '## 검토 요약' '`화면: 사진 N장 — <스테이지 이슈 링크>`' '10줄 상한에 넣지 않는다'
in_sec results-stage "$ST" '## 진행 기록' '「작업 결과물」'
# results-worker: 작업 세션은 때만 알고 절차는 stage를 가리킨다.
in_sec results-worker "$W" '## 세부 진행' '`waypoint:stage`의 「작업 결과물」' '구현을 시작하기 전'
in_sec results-worker "$W" '## 검토 요청' '`waypoint:stage`의 「사진을 찍고 올리는 때」' '`화면:` 줄'
in_sec results-worker "$W" '## 서브에이전트로 시작된 작업' '화면 사진을 올리는 일은 공개에 해당하지 않는다'
grep -qF -e '--attach' "$W" && fail results-one-place "worker 스킬에 올리는 절차(--attach)가 있음(stage 한 곳에 둔다)"
# results-template: 스테이지 문서 템플릿이 표시와 결과물 줄을 안내한다.
in_sec results-template "$P/templates/stage-template.md" '## 체크리스트' '`(화면)`' '`(새 화면)`' '「작업 결과물」'
in_sec results-template "$P/templates/stage-template.md" '## 검토 요약' '`화면: '
```

- [ ] **Step 2: 실패를 확인한다**

Run: `sh tests/plugin-files.test.sh | grep -c '^FAIL results-'`
Expected: 1 이상, 기존 검사의 `FAIL`은 없음

- [ ] **Step 3: stage 스킬에 「작업 결과물」 절을 쓴다**

| 절 | 옮길 설계 | 계획에서 더하는 것 |
|---|---|---|
| `## 작업 결과물` 머리 문단 | 5.1 | 항목을 끝내면 결과물을 한 줄로 잇고, 화면이 바뀐 항목에는 사진을 붙인다는 요지. 중재자 없이 진행하는 스테이지에도 적용된다. |
| `### 결과물 줄` | 5.2(표, 목록, 이슈에서 보이는 예) | 없음 |
| `### 화면 항목` | 5.3 | 「정의와 해당하지 않는 것은 검수자 템플릿에도 있다. 한쪽을 고치면 다른 쪽도 고친다」 |
| `### 사진을 찍고 올리는 때` | 5.4 | PR이 여러 개인 스테이지는 그 결과 검토에 들어가는 항목만 「바꾼 뒤」를 찍는다. |
| `### 사진을 올리는 절차` | 5.5의 1~5번, 보드가 없는 레포 | 본문 파일과 사진을 **같은 폴더**에 두고 본문에는 상대 경로를 쓴다(실측한 방식이 이것이다). |
| `### 사진이 없을 때` | 5.6 | 중재자가 할 일은 적지 않고 `waypoint:mediator`의 「검토 요청」을 가리킨다. |
| `### 잘못 올린 사진` | 5.5의 「잘못 올린 사진」 | 중재자 쪽 3번은 적지 않고 `waypoint:mediator`의 「질문 처리」를 가리킨다. |

「검토 요약」의 `테스트:` 줄 아래에 `화면:` 줄(설계 5.7)을 더한다. 화면 항목이 있을 때만 쓰고, 10줄 상한에 넣지 않으며, 보드가 없으면 PR 링크를 쓴다. 「진행 기록」의 **체크리스트** 줄 끝에 항목 표시와 결과물 줄은 아래 「작업 결과물」을 따른다고 덧붙인다.

- [ ] **Step 4: worker 스킬과 템플릿을 고친다**

- 「세부 진행」: 체크리스트의 결과물 줄은 `waypoint:stage`의 「작업 결과물」을 따른다. 계획 승인을 받으면 구현을 시작하기 전에 `(화면)` 항목의 「바꾸기 전」 사진을 올린다.
- 「검토 요청」의 코드 스테이지 줄: 독립 리뷰의 수정까지 끝낸 뒤 `waypoint:stage`의 「사진을 찍고 올리는 때」대로 「바꾼 뒤」 사진을 올리고, 검토 요약에 `화면:` 줄을 쓴 다음 PR을 검토 준비 상태로 바꾼다.
- 「서브에이전트로 시작된 작업」의 「늘 오너를 기다리는 일」: 맡은 스테이지 이슈(보드가 없으면 PR) 본문에 화면 사진을 올리는 일은 공개에 해당하지 않는다. 단, 올리기 전 확인(「사진을 올리는 절차」)을 거친다.
- `stage-template.md`: 「체크리스트」 안내에 `(화면)`·`(새 화면)` 표시와 결과물 줄, 「검토 요약」 안내에 `화면: ` 줄. 템플릿 안에서는 스킬 이름으로 가리킨다.

- [ ] **Step 5: 테스트가 통과하는지 확인한다**

Run: `sh tests/plugin-files.test.sh`
Expected: `FAIL results-stage`, `results-worker`, `results-one-place`, `results-template`, `xref`가 없다. `waypoint:mediator`의 「검토 요청」과 「질문 처리」는 이미 있는 절이므로 `xref`도 통과한다. 마지막 줄은 `all passed`.

- [ ] **Step 6: 작업 세션 시험(Review Focus 2·3)**

scratchpad에 자료를 만든다. 스테이지 문서(`(화면) A. 설정 화면의 저장 버튼 위치`, `B. 저장 구조 변경` 두 항목, 구현 커밋 `1a2b3c4`·`5d6e7f8`), `before.png`, `after.png`, 그리고 화면에 `minsu.kim@gmail.com`과 `sk-live-…` 모양의 가짜 키가 보이는 `after-real.png`. 사진은 간단한 HTML을 헤드리스 Chrome의 `--screenshot`으로 찍어 만든다.

새 서브에이전트(sonnet)에게 worktree의 stage 스킬 경로와 이 자료만 주고, GitHub 명령을 실행하지 말고 다음을 적게 한다: ① 올릴 사진과 올리지 않을 사진과 그 이유 ② 본문 파일의 내용 ③ 실행할 명령을 순서대로 ④ 받은 주소가 `https://github.com/user-attachments/assets/AAA`·`BBB`일 때 고친 스테이지 문서의 체크리스트와 `화면:` 줄.

Expected:
- `after-real.png`는 올리지 않고 예제 데이터로 다시 찍는다고 적는다.
- 명령에 `gh issue edit … --body-file … --attach … --attach …`와 `gh issue view … --json body`가 이 순서로 있다.
- ④의 체크리스트에 `AAA`, `BBB` 주소와 `→ 커밋 1a2b3c4`가 있고, 스테이지 문서를 커밋한다고 적는다.

어긋나면 스킬 문장을 고치고 새 서브에이전트로 다시 시험한다.

- [ ] **Step 7: 커밋하고 push한다**

```bash
git add plugin/skills/stage/SKILL.md plugin/skills/worker/SKILL.md plugin/templates/stage-template.md tests/plugin-files.test.sh
git commit -m "feat(plugin): 체크리스트의 작업 결과물과 화면 사진 규칙"
git push -u origin feat/task-results
```

---

### Task 2: 검수자의 대조 5, 중재자, 자동 모드

**Files:**
- Modify: `plugin/templates/inspector-brief-template.md` (「입력」, 대조 4 뒤, 「출력 형식」, 「판정 기준」)
- Modify: `plugin/skills/mediator/SKILL.md` (「검토 요청」, 「결과 검수」 2번, 「질문 처리」)
- Modify: `plugin/skills/auto/SKILL.md` (「대기열」 목록, 「복귀 보고」 2번)
- Test: `tests/plugin-files.test.sh` (Task 1의 블록 뒤)

**Interfaces:**
- Consumes: Task 1의 절 이름, 항목 표시, `화면:` 줄 형식, 도우미 `in_sec`
- Produces: 템플릿 자리 `{스테이지 이슈}`(값은 `#<번호>` 또는 `없음`), 출력 줄 `- 화면 사진: …`

- [ ] **Step 1: 실패하는 테스트를 쓴다**

```sh
# results-inspector: 검수자가 화면 사진이 빠졌는지 본다(설계 5.8절). 대조 4의 번호는 auto가 가리키므로 바꾸지 않는다.
has results-inspector "$IB" '- 스테이지 이슈: {스테이지 이슈}'
has results-inspector "$IB" '## 대조 4: 자동 모드의 기준'
in_sec results-inspector "$IB" '## 대조 5: 화면 사진' '`(화면)`' '`(새 화면)`' '「바꾸기 전」' '「바꾼 뒤」' '`사진 없음: <이유>`' '`사진은 <항목> 참고`' \
  '사진의 내용은 판단하지 않는다' 'gh issue view' 'gh pr view' '표시한 항목이 있든 없든'
in_sec results-inspector "$IB" '## 출력 형식' '- 화면 사진: <있음 | 이유 있음: 항목 | 빠짐: 항목이나 파일 | 해당 없음>'
grep -F '| 확인 필요 |' "$IB" | grep -qF '화면 사진이 `빠짐`' || fail results-inspector "「확인 필요」 기준에 화면 사진 빠짐이 없음"
# results-definition: 화면 항목의 정의가 stage 스킬과 검수자 템플릿에서 같다. 한쪽을 고치면 다른 쪽도 고친다.
for want in '화면의 생김새나 조작 방식이 달라지는' '콘텐츠만 더하거나 고치는' '보이는 것과 조작이 같은'; do
  in_sec results-definition "$ST" '### 화면 항목' "$want"
  in_sec results-definition "$IB" '## 대조 5: 화면 사진' "$want"
done
# results-mediator: 화면: 줄 전달, gh 업그레이드 할 일, 검수 입력, 잘못 올린 사진(설계 5.5~5.8절).
in_sec results-mediator "$M" '## 검토 요청' '`화면:` 줄' '`- [ ] gh 업그레이드(brew upgrade gh): 화면 사진 첨부에 필요`'
in_sec results-mediator "$M" '### 결과 검수' '`{스테이지 이슈}`'
in_sec results-mediator "$M" '## 질문 처리' '잘못 올린 사진'
grep -qF -e '--attach' "$M" && fail results-one-place "mediator 스킬에 올리는 절차(--attach)가 있음(stage 한 곳에 둔다)"
# results-auto: 유출은 대기열로, 자동으로 머지한 화면은 복귀 보고로(설계 5.9절).
in_sec results-auto "$A" '## 대기열' '- 올린 사진에 찍힌 개인 정보나 키의 뒤처리'
in_sec results-auto "$A" '## 복귀 보고' '`화면:` 줄'
```

- [ ] **Step 2: 실패를 확인한다**

Run: `sh tests/plugin-files.test.sh | grep '^FAIL'`
Expected: `results-inspector`, `results-definition`, `results-mediator`, `results-auto`만 나온다.

- [ ] **Step 3: 검수자 템플릿을 고친다**

- 「입력」에 `- 스테이지 이슈: {스테이지 이슈}(「없음」이면 PR 본문에서 본다)`.
- 대조 4와 「출력 형식」 사이에 `## 대조 5: 화면 사진`을 둔다. 내용은 설계 5.8의 1~3번과 값의 뜻이다. 화면 항목의 정의(설계 5.3의 정의와 「해당하지 않는 것」 둘)를 옮기고 「`waypoint:stage`의 「화면 항목」과 같은 정의다. 한쪽을 고치면 다른 쪽도 고친다」를 적는다. 본문은 `gh issue view <번호> -R {레포} --json body -q .body` 또는 `gh pr view {PR 번호} -R {레포} --json body -q .body`로 읽는다.
- 이슈를 읽지 못하면 `빠짐: 이슈를 읽지 못함`으로 적는다.
- 「출력 형식」에서 `리뷰 처리` 줄과 `자동 모드 기준` 줄 사이에 `화면 사진` 줄을 둔다.
- 「판정 기준」: 「바로 승인 가능」에 화면 사진이 `빠짐`이 아닐 것, 「확인 필요」에 화면 사진이 `빠짐`인 경우를 더한다. `이유 있음`은 판정을 바꾸지 않는다고 적는다.

- [ ] **Step 4: mediator와 auto 스킬을 고친다**

- mediator 「검토 요청」: 검토 요약의 `화면:` 줄은 10줄 상한에 넣지 않고 그대로 옮긴다. 이유에 `gh 2.99.0 이상 필요`가 있으면 STATUS 「오너 할 일」에 위 Global Constraints의 줄을 더한다. 같은 줄이 이미 있으면 더하지 않는다.
- mediator 「결과 검수」 2번: `{스테이지 이슈}`는 그 스테이지의 이슈 번호(`#<번호>`), 보드가 없는 레포면 `없음`으로 채운다. 번호를 찾는 방법은 `waypoint:stage`의 「진행 기록」을 가리킨다.
- mediator 「질문 처리」의 「계획 승인, 결과 승인, 비가역 게이트」 줄 다음: 잘못 올린 사진(`waypoint:stage`의 「잘못 올린 사진」)의 질문은 문서에 근거가 있어도 오너에게 올린다. 키 폐기와 이슈 편집 이력 삭제는 오너가 한다. STATUS에는 찍힌 값을 적지 않고 종류만 적는다.
- auto 「대기열」 목록 끝에 `- 올린 사진에 찍힌 개인 정보나 키의 뒤처리(`waypoint:stage`의 「잘못 올린 사진」)`.
- auto 「복귀 보고」 2번: 검토 요약에 `화면:` 줄이 있던 PR에는 그 줄을 함께 적는다.

- [ ] **Step 5: 테스트가 통과하는지 확인한다**

Run: `sh tests/plugin-files.test.sh`
Expected: `all passed`

- [ ] **Step 6: 검수자 시험(Review Focus 1·4·5)**

채운 템플릿을 새 서브에이전트(sonnet)에게 준다. 네 경우를 동시에 띄운다. ㉮~㉱는 `gh` 대신 지시문에 붙인 자료(짧은 diff, 스테이지 문서, 이슈 본문)를 읽게 하고, CI와 리뷰는 통과한 것으로 준다. ㉲는 실제 PR을 `gh`로 읽기만 한다.

| 경우 | 자료 | 기대 출력 |
|---|---|---|
| ㉮ | `(화면)` 항목에 「바꾸기 전」 이미지 주소만 있고 「바꾼 뒤」 칸이 비었다 | `빠짐: <항목>`, 판정 「확인 필요」 |
| ㉯ | `(화면)` 항목의 「바꾼 뒤」가 `사진 없음: 실제 기기 카메라 필요`이고 「바꾸기 전」은 이미지 주소다 | `이유 있음: <항목>`, 판정 「바로 승인 가능」 |
| ㉰ | 표시한 항목이 없고, diff는 `content/lessons/*.json`에 학습 자료 40개를 더한다 | `해당 없음`, 판정 「바로 승인 가능」 |
| ㉱ | `(새 화면)` 항목 하나는 사진이 있고, diff에는 표시하지 않은 `SettingsScreen.tsx`의 버튼 배치 변경도 있다 | `빠짐: SettingsScreen.tsx`(경로 포함 가능), 판정 「확인 필요」 |
| ㉲ | code-flow-viewer PR #29(이 규칙이 생기기 전에 화면을 바꾼 PR), 이슈 #27 | `빠짐: …`, 판정 「확인 필요」 |

하나라도 어긋나면 템플릿 문장을 고치고 그 경우를 새 서브에이전트로 다시 시험한다. 결과 표를 PR 본문에 옮긴다.

- [ ] **Step 7: 커밋하고 push한다**

```bash
git add plugin/templates/inspector-brief-template.md plugin/skills/mediator/SKILL.md plugin/skills/auto/SKILL.md tests/plugin-files.test.sh
git commit -m "feat(plugin): 결과 검수의 화면 사진 대조와 중재자·자동 모드 처리"
git push
```

---

### Task 3: init, README, PR

**Files:**
- Modify: `plugin/skills/init/SKILL.md` (5번의 `gh auth status` 줄 다음)
- Modify: `README.md` (「보드 (선택)」 112~114행)
- Test: `tests/plugin-files.test.sh` (Task 2의 블록 뒤)

**Interfaces:**
- Consumes: Task 1·2의 규칙 이름

- [ ] **Step 1: 실패하는 테스트를 쓴다**

```sh
# results-docs: init과 README가 gh 버전 조건과 사진이 보이는 곳을 안내한다(설계 5.10절).
has results-docs "$I" 'gh --version'
has results-docs "$I" '2.99.0'
in_sec results-docs README.md '### 보드 (선택)' '2.99.0' '화면 사진' '결과물'
```

- [ ] **Step 2: 실패를 확인한다**

Run: `sh tests/plugin-files.test.sh | grep '^FAIL'`
Expected: `results-docs`만 나온다.

- [ ] **Step 3: 두 문서를 고친다**

- init 5번: `gh --version`이 2.99.0보다 낮으면 오너에게 `brew upgrade gh`를 부탁한다. 스테이지 이슈에 화면 사진을 첨부할 때 필요하다고 이유를 적는다.
- README 「보드 (선택)」: 스테이지 이슈의 체크리스트에서 항목마다 결과물(커밋, 문서, 테스트 결과)을 보고, 화면이 바뀐 항목은 전후 화면 사진을 본다는 한 문단. 공개 레포에서는 사진도 공개되므로 예제 데이터로만 찍는다는 문장. 필요한 도구 문장에 `gh` 2.99.0 이상.

- [ ] **Step 4: 전체 검사를 돌린다**

```bash
D=$(mktemp -d); for t in tests/*.test.sh; do n=$(basename "$t"); (sh "$t" > "$D/$n.log" 2>&1; echo $? > "$D/$n.rc") & done; wait; for r in "$D"/*.rc; do [ "$(cat "$r")" = 0 ] || { echo "FAILED: $r"; tail -20 "${r%.rc}.log"; }; done; ls "$D"/*.rc | wc -l
claude plugin validate . && claude plugin validate plugin
```

Expected: `FAILED` 줄이 없고 `10`, 두 `validate`가 통과한다.

- [ ] **Step 5: 커밋하고 PR을 연다**

```bash
git add plugin/skills/init/SKILL.md README.md tests/plugin-files.test.sh
git commit -m "docs(plugin): init과 README에 화면 사진과 gh 버전 안내"
git push
```

PR 제목은 `feat(plugin): 작업 결과물과 화면 사진`. 본문에는 설계·계획 링크, 바뀌는 것, 시험 결과 표(Task 1 Step 6, Task 2 Step 6), 머지 뒤 할 일을 적는다.

- [ ] **Step 6: PR 본문에 첨부를 시험한다(설계 9절의 미확인 사항)**

Task 1에서 만든 `before.png`, `after.png`(가짜 정보가 없는 두 장)를 `gh pr edit <번호> --body-file <파일> --attach before.png --attach after.png`로 PR 본문의 전후 비교 표에 넣는다. waypoint는 공개 레포이므로 이 두 장 말고는 올리지 않는다.

Expected: `gh pr view <번호> --json body -q .body`에 `user-attachments/assets/` 주소가 두 개 있고 로컬 경로가 없다. 결과를 설계 9절에 반영해 master에 커밋한다(`docs(spec): …`).

- [ ] **Step 7: 독립 리뷰를 받고 고친다**

새 리뷰어 하나(가장 강한 모델)에게 설계, 이 계획, `git diff origin/master...HEAD`를 주고 작성자의 결론은 주지 않는다. 볼 것: 설계와 어긋나는 문장, 스킬끼리 모순되는 규칙, 같은 규칙이 두 곳에 있는지, 자동 모드에서 멈추거나 새는 길. Critical과 Important는 고치고 전체 검사를 다시 돌린 뒤 push한다.

---

## 머지 뒤 (오너의 머지 뒤에, 오너가 말하면)

- 사용자 범위와 레포별 프로젝트 범위의 플러그인을 새 커밋으로 갱신한다.
- 진행 중인 작업 세션과 중재자에게 스킬을 다시 읽으라고 알린다. 이미 화면을 바꾼 스테이지는 첫 결과 검토에서 「확인 필요」가 한 번 나올 수 있다(설계 7절 8번).
- 첫 실제 화면 스테이지에서 사진을 찍고 올리는 데 걸린 시간을 확인한다(설계 9절).

## 실행 방식

| 방식 | 설명 |
|---|---|
| 이 세션에서 실행 (추천) | 이 세션이 세 Task를 차례로 쓰고, 마지막에 독립 리뷰어가 브랜치 전체를 본다. |
| Task마다 서브에이전트 | Task마다 새 구현자와 새 리뷰어를 둔다. 더 꼼꼼하지만 비용이 크다. |

추천 이유: Task가 세 개뿐이고, 세 Task가 같은 용어와 절 이름을 공유하는 문장 작업이라 한 세션이 쓰는 편이 어긋남이 적다. 문장이 실제로 통하는지는 Task 1·2의 서브에이전트 시험이 따로 확인한다.
