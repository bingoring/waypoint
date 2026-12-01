#!/bin/sh
# CI 템플릿(plugin/templates/ci/)의 동작과 구조를 검사한다.
# 템플릿은 이 레포에서 실행되지 않으므로, run 스크립트를 꺼내 가짜 gh·docker와 임시 git 레포로 직접 돌린다.
# 실행: sh tests/ci-templates.test.sh (레포 루트에서). 필요: python3 + PyYAML, jq, git, bash

ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
cd "$ROOT" || exit 1
C=plugin/templates/ci
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
fails=0

fail() { echo "FAIL $1: $2"; fails=$((fails + 1)); }

# ---- check-sh: scripts/check 템플릿 ----
# mk_check <레포 폴더> <단계 줄들>: 템플릿을 <레포>/scripts/check 로 복사하고, 표시 줄 사이를 <단계 줄들>로 바꾼다.
# <단계 줄들>이 비면 템플릿을 그대로 둔다.
mk_check() {
  mkdir -p "$1/scripts"
  if [ -z "$2" ]; then
    cp "$C/check.sh" "$1/scripts/check"
  else
    STEPS=$2 awk '
      /^# >>> 검사 >>>$/ { print; print ENVIRON["STEPS"]; skip = 1; next }
      /^# <<< 검사 <<<$/ { skip = 0 }
      !skip { print }' "$C/check.sh" > "$1/scripts/check"
  fi
}
# run_check <레포 폴더>: 다른 폴더(/)에서 실행하고 출력과 종료 코드를 out, code 에 둔다.
run_check() { out=$(cd / && sh "$1/scripts/check" 2>&1); code=$?; }

if [ -f "$C/check.sh" ]; then
  [ "$(head -n 1 "$C/check.sh")" = '#!/bin/sh' ] || fail check-sh "첫 줄이 #!/bin/sh 가 아님"
  grep -qx 'set -eu' "$C/check.sh" || fail check-sh "set -eu 줄 없음"
  grep -qx '# >>> 검사 >>>' "$C/check.sh" && grep -qx '# <<< 검사 <<<' "$C/check.sh" \
    || fail check-sh "검사 자리 표시 줄 없음"

  mk_check "$T/c-empty" ''
  run_check "$T/c-empty"
  [ "$code" -ne 0 ] || fail check-sh "단계가 없는데 성공함"
  printf '%s\n' "$out" | grep -qF 'scripts/check: 검사가 하나도 없다' || fail check-sh "단계 없음 안내 없음: $out"

  mk_check "$T/c-pass" "$(printf 'step 하나 true\nstep 둘 true')"
  run_check "$T/c-pass"
  [ "$code" -eq 0 ] || fail check-sh "모두 통과인데 종료 코드 $code: $out"
  printf '%s\n' "$out" | grep -qxF '==> 하나' || fail check-sh "단계 이름 줄 없음: $out"
  [ "$(printf '%s\n' "$out" | tail -n 1)" = 'scripts/check: 2단계 통과' ] || fail check-sh "마지막 줄이 다름: $out"

  mk_check "$T/c-fail" "$(printf 'step 하나 true\nstep 둘 false\nstep 셋 true')"
  run_check "$T/c-fail"
  [ "$code" -eq 1 ] || fail check-sh "실패 단계가 있는데 종료 코드 $code"
  printf '%s\n' "$out" | grep -qF 'scripts/check: 둘 실패 (1단계 통과 뒤)' || fail check-sh "실패 안내가 다름: $out"
  printf '%s\n' "$out" | grep -qF '==> 셋' && fail check-sh "실패 뒤 단계를 계속 돌림"

  mk_check "$T/c-root" 'step 위치 test -f marker'
  : > "$T/c-root/marker"
  run_check "$T/c-root"
  [ "$code" -eq 0 ] || fail check-sh "레포 루트에서 돌지 않음: $out"
else
  fail check-sh "$C/check.sh 없음"
fi

# ---- 워크플로 템플릿 공통 도우미 ----
# 임시 git 레포가 사용자 설정(훅, 서명)을 읽지 않게 한다.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

if python3 -c 'import yaml' 2>/dev/null; then
  HAVE_YAML=1
else
  HAVE_YAML=0
  fail ci-yaml "PyYAML 없음(pip3 install pyyaml). 워크플로 템플릿 검사를 하지 못함"
fi

# y2j <yml>: YAML을 JSON으로 바꾼다. PyYAML은 on: 키를 True로 읽으므로 "on"으로 되돌린다.
y2j() {
  python3 -c 'import sys, json, yaml
d = yaml.safe_load(open(sys.argv[1], encoding="utf-8"))
if True in d: d["on"] = d.pop(True)
print(json.dumps(d))' "$1"
}
# jcheck <검사 이름> <JSON 파일> <jq 식> <설명>: 식이 true가 아니면 실패.
jcheck() { [ "$(jq -r "$3" "$2" 2>&1)" = true ] || fail "$1" "$4"; }
# run_of <JSON 파일> <잡> <단계 name>: 그 단계의 run 스크립트를 파일로 꺼내 경로를 R 에 둔다.
# 하위 셸에서 부르면 fail 이 사라지므로 $( ) 로 부르지 않는다. 단계가 없으면 늘 실패하는 스크립트를 둔다.
run_of() {
  R="$T/run-$2-$(printf '%s' "$3" | cksum | cut -d' ' -f1).sh"
  jq -r --arg j "$2" --arg s "$3" '.jobs[$j].steps[] | select(.name == $s) | .run' "$1" > "$R"
  if [ ! -s "$R" ] || [ "$(cat "$R")" = null ]; then
    fail run-of "$2 잡에 '$3' 단계가 없음"
    echo 'exit 99' > "$R"
  fi
}
# brun <스크립트>: GitHub 기본 셸처럼 bash -e 로 돌리고 출력과 종료 코드를 out, code 에 둔다.
brun() { out=$(bash -e "$1" 2>&1); code=$?; }

# 가짜 docker: -v <경로>:/src 의 경로가 $RUNNER_TEMP/base 이면 FAKE_BASE_*, 아니면 FAKE_HEAD_* 를 낸다.
FB="$T/fakebin"
mkdir -p "$FB"
cat > "$FB/docker" <<'EOF'
#!/bin/sh
echo "docker $*" >> "${FAKE_LOG:-/dev/null}"
src=
prev=
for a in "$@"; do
  [ "$prev" = -v ] && src=${a%%:*}
  prev=$a
done
if [ "$src" = "$RUNNER_TEMP/base" ]; then out=${FAKE_BASE_OUT:-} code=${FAKE_BASE_CODE:-0}; else out=${FAKE_HEAD_OUT:-} code=${FAKE_HEAD_CODE:-0}; fi
[ -n "$out" ] && printf '%s\n' "$out"
exit "$code"
EOF
chmod +x "$FB/docker"
# vulns <패키지 id>...: osv-scanner JSON 결과를 만든다(예: vulns "lodash X" "lodash Y").
vulns() {
  for v in "$@"; do printf '%s\n' "$v"; done | jq -Rn '{results: [{packages: [inputs | split(" ") | {package: {name: .[0]}, vulnerabilities: [{id: .[1]}]}]}]}' -c
}

# mk_merge_ref <폴더> <PR이 바꿀 파일>: base 커밋 위에 PR 커밋을 만들고, GitHub의 PR 머지 ref처럼
# HEAD^1 = base, HEAD^2 = PR 인 머지 커밋을 체크아웃해 둔다.
mk_merge_ref() {
  git init -q -b master "$1"
  (
    cd "$1" || exit 1
    echo a > a.txt && git add a.txt && git commit -q -m base
    git checkout -q -b pr
    mkdir -p "$(dirname "$2")" && echo x > "$2" && git add "$2" && git commit -q -m pr
    git checkout -q --detach master
    git merge -q --no-ff pr -m merge-ref
  )
}

# ---- ci-pr: PR 관문 템플릿 ----
P="$C/pr.yml"
if [ ! -f "$P" ]; then
  fail ci-pr "$P 없음"
elif [ "$HAVE_YAML" = 1 ]; then
  PJ="$T/pr.json"
  y2j "$P" > "$PJ" || fail ci-pr "YAML을 읽지 못함"
  jcheck ci-pr "$PJ" '.permissions == {"contents": "read"}' "최상단 permissions 가 contents: read 하나가 아님"
  jcheck ci-pr "$PJ" '[.jobs[] | select(has("permissions"))] | length == 0' "잡 단위 permissions 가 있음"
  jcheck ci-pr "$PJ" '(.on | keys) == ["pull_request", "push"]' "트리거가 pull_request·push 가 아님"
  jcheck ci-pr "$PJ" '(.on.pull_request // {}) | (has("paths") or has("paths-ignore") or has("branches")) | not' "pull_request 에 경로·브랜치 필터가 있음"
  jcheck ci-pr "$PJ" '.on.push.branches == ["<기본 브랜치>"]' "push.branches 가 자리 표시 하나가 아님"
  jcheck ci-pr "$PJ" '.concurrency | has("cancel-in-progress")' "concurrency.cancel-in-progress 없음"
  jcheck ci-pr "$PJ" '[.jobs[] | select(has("timeout-minutes") | not)] | length == 0' "timeout-minutes 가 없는 잡이 있음"
  jcheck ci-pr "$PJ" '.jobs["ci-ok"].name == "ci-ok" and .jobs["ci-ok"].if == "always()"' "ci-ok 의 name 이나 if: always() 가 다름"
  jcheck ci-pr "$PJ" '(.jobs["ci-ok"].needs | sort) == ([.jobs | keys[] | select(. != "ci-ok")] | sort)' "ci-ok 의 needs 가 다른 잡 전부가 아님"
  jcheck ci-pr "$PJ" '.jobs.block | has("if") | not' "자리 표시 block 잡에 if 가 있음(채우지 않아도 건너뛸 수 있음)"
  # 출력 이름을 빠뜨리거나 틀리면 빈 문자열이 된다. == 'true' 조건은 그때 조용히 건너뛰므로 != 'false' 로 쓴다.
  jcheck ci-pr "$PJ" '.jobs["deps-vuln"].if | test("outputs\\.deps != .false.")' "deps-vuln 조건이 != 'false' 가 아님(출력이 없으면 건너뜀)"

  # ci-ok: 모든 결과가 success·skipped 일 때만 통과한다.
  run_of "$PJ" ci-ok '관문 잡의 결과를 확인한다'
  NEEDS='{"a":{"result":"success","outputs":{}},"b":{"result":"skipped","outputs":{}}}' brun "$R"
  [ "$code" -eq 0 ] || fail ci-pr-ok "success·skipped 인데 실패: $out"
  NEEDS='{"changes":{"result":"failure","outputs":{}},"block":{"result":"skipped","outputs":{}}}' brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr-ok "앞 잡 failure·뒤 잡 skipped 인데 통과"
  printf '%s\n' "$out" | grep -qF changes || fail ci-pr-ok "실패한 잡 이름을 찍지 않음: $out"
  NEEDS='{"a":{"result":"cancelled","outputs":{}}}' brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr-ok "cancelled 인데 통과"
  NEEDS='{"a":{"result":"neutral","outputs":{}}}' brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr-ok "알 수 없는 결과인데 통과"
  NEEDS='{}' brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr-ok "잡이 하나도 없는데 통과"
  NEEDS='not json' brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr-ok "needs 를 읽지 못했는데 통과"

  # changes: PR이 바꾼 파일로 출력을 정한다. push 이거나 .github/ 가 바뀌면 모두 true.
  run_of "$PJ" changes '바뀐 경로로 돌 잡을 정한다'
  for c in 'pubspec.lock pull_request deps=true' 'README.md pull_request deps=false' \
           '.github/workflows/x.yml pull_request deps=true' 'README.md push deps=true'; do
    set -- $c
    d="$T/chg-$(printf '%s' "$1$2" | cksum | cut -d' ' -f1)"
    mk_merge_ref "$d" "$1"
    : > "$d.out"
    (cd "$d" && EVENT=$2 GITHUB_OUTPUT="$d.out" bash -e "$R") > /dev/null 2>&1 || fail ci-pr-changes "$1 $2: 실패로 끝남"
    grep -qx "$3" "$d.out" || fail ci-pr-changes "$1 $2: $3 아님($(tr '\n' ' ' < "$d.out"))"
  done
  d="$T/chg-linear"
  git init -q -b master "$d" && (cd "$d" && echo a > a && git add a && git commit -q -m one)
  (cd "$d" && EVENT=pull_request GITHUB_OUTPUT="$d.out" bash -e "$R") > /dev/null 2>&1 \
    && fail ci-pr-changes "PR 이벤트인데 머지 커밋이 아니어도 통과함"
  # 채우는 사람이 정규식을 잘못 쓰면(괄호 누락) 「안 바뀜」이 아니라 실패로 끝나야 한다.
  R2="$T/changes-badre.sh"
  awk '{ print } /^emit deps / { print "emit bad '\''^(app/'\''" }' "$R" > "$R2"
  grep -qF "emit bad" "$R2" || fail ci-pr-changes "시험용 emit 줄을 넣지 못함"
  d="$T/chg-badre"
  mk_merge_ref "$d" app/x.dart
  (cd "$d" && EVENT=pull_request GITHUB_OUTPUT="$d.out" bash -e "$R2") > /dev/null 2>&1 \
    && fail ci-pr-changes "emit 정규식 오류를 「바뀌지 않음」으로 넘김"

  # rebase: PR 쪽에 base를 머지한 커밋이 있으면 실패한다.
  run_of "$PJ" rebase 'base를 머지한 커밋이 없는지 확인한다'
  for kind in merged linear; do
    d="$T/rb-$kind"
    git init -q -b master "$d"
    (
      cd "$d" || exit 1
      echo a > a && git add a && git commit -q -m A
      git checkout -q -b pr && echo p > p && git add p && git commit -q -m P
      git checkout -q master && echo b > b && git add b && git commit -q -m B
      git checkout -q pr
      if [ "$kind" = merged ]; then git merge -q --no-ff master -m 'merge base'; else git rebase -q master; fi
      git update-ref refs/remotes/origin/master master
      git checkout -q --detach master && git merge -q --no-ff pr -m merge-ref
    )
    (cd "$d" && BASE_REF=master bash -e "$R") > /dev/null 2>&1
    rc=$?
    if [ "$kind" = merged ]; then [ "$rc" -ne 0 ] || fail ci-pr-rebase "base 머지 커밋이 있는데 통과"
    else [ "$rc" -eq 0 ] || fail ci-pr-rebase "선형 PR인데 실패"; fi
  done

  # deps-vuln: base와 head를 각각 스캔해 head에만 있는 취약점이 있으면 실패한다.
  run_of "$PJ" deps-vuln '이 PR이 들여온 취약점만 막는다'
  d="$T/dv"
  mk_merge_ref "$d" package-lock.json
  dv() {  # dv <base 결과> <head 결과> <head 종료 코드>
    rm -rf "$T/rt" && mkdir -p "$T/rt"
    (cd "$d" && git worktree prune && PATH="$FB:$PATH" RUNNER_TEMP="$T/rt" FAKE_BASE_OUT=$1 FAKE_HEAD_OUT=$2 FAKE_HEAD_CODE=$3 \
      bash -e "$R" 2>&1)
  }
  out=$(dv "$(vulns 'lodash X')" "$(vulns 'lodash X' 'lodash Y')" 1); code=$?
  [ "$code" -ne 0 ] || fail ci-pr-deps "새 취약점이 있는데 통과"
  printf '%s\n' "$out" | grep -qF 'lodash Y' || fail ci-pr-deps "새 취약점을 찍지 않음: $out"
  printf '%s\n' "$out" | grep -qF 'lodash X' && fail ci-pr-deps "원래 있던 취약점까지 찍음: $out"
  out=$(dv "$(vulns 'lodash X')" "$(vulns 'lodash X')" 1); code=$?
  [ "$code" -eq 0 ] || fail ci-pr-deps "원래 있던 취약점만 있는데 실패: $out"
  out=$(dv "$(vulns 'lodash X')" '' 128); code=$?
  [ "$code" -eq 0 ] || fail ci-pr-deps "head에 패키지가 없을 때(128) 실패: $out"
  out=$(dv "$(vulns 'lodash X')" '' 127); code=$?
  [ "$code" -ne 0 ] || fail ci-pr-deps "스캐너 오류(127)인데 통과"
  # 결과를 읽지 못하면(JSON 아님, 형식 변경) 「새 취약점 없음」으로 넘기지 않는다.
  out=$(dv "$(vulns 'lodash X')" "$(printf 'log line\n%s' "$(vulns 'lodash X' 'lodash Y')")" 1); code=$?
  [ "$code" -ne 0 ] || fail ci-pr-deps "head 결과가 JSON이 아닌데 통과(pipefail 없음)"
  out=$(dv "$(vulns 'lodash X')" '{"results":[]}' 1); code=$?
  [ "$code" -ne 0 ] || fail ci-pr-deps "스캐너가 취약점 있음(1)인데 읽은 id가 0개여도 통과"

  # block: 채우지 않은 자리 표시는 실패한다.
  run_of "$PJ" block '블록 잡을 채운다'
  brun "$R"
  [ "$code" -ne 0 ] || fail ci-pr "자리 표시 block 잡이 성공함"
fi

# 가짜 gh: 호출을 FAKE_LOG 에 적고, issue list 에는 FAKE_GH_ISSUES, api 에는 FAKE_GH_API 를 낸다.
cat > "$FB/gh" <<'EOF'
#!/bin/sh
echo "gh $*" >> "${FAKE_LOG:-/dev/null}"
case "$1 $2" in
  "issue list") printf '%s\n' "${FAKE_GH_ISSUES:-[]}" ;;
  "issue create" | "issue comment") ;;
  api*) printf '%s\n' "${FAKE_GH_API:-{\}}" ;;
esac
EOF
chmod +x "$FB/gh"

# ---- ci-periodic: 주기 검사 템플릿 ----
Q="$C/periodic.yml"
if [ ! -f "$Q" ]; then
  fail ci-periodic "$Q 없음"
elif [ "$HAVE_YAML" = 1 ]; then
  QJ="$T/periodic.json"
  y2j "$Q" > "$QJ" || fail ci-periodic "YAML을 읽지 못함"
  jcheck ci-periodic "$QJ" '.permissions == {"contents": "read"}' "최상단 permissions 가 contents: read 하나가 아님"
  jcheck ci-periodic "$QJ" '(.on | keys) == ["schedule", "workflow_dispatch"]' "트리거가 schedule·workflow_dispatch 가 아님"
  jcheck ci-periodic "$QJ" '[.jobs | to_entries[] | select(.value | has("permissions")) | .key] == ["report"]' "report 밖의 잡에 permissions 가 있음"
  jcheck ci-periodic "$QJ" '.jobs.report.permissions == {"contents": "read", "issues": "write"}' "report 의 permissions 가 contents: read, issues: write 가 아님"
  jcheck ci-periodic "$QJ" '[.jobs[] | select(has("timeout-minutes") | not)] | length == 0' "timeout-minutes 가 없는 잡이 있음"
  jcheck ci-periodic "$QJ" '.jobs.report.if == "always()" and (.jobs.report.needs | sort) == ["nightly", "vuln-scan"]' "report 가 always() 로 vuln-scan·nightly 뒤에 돌지 않음"
  # nightly 를 채워도 스위트 실패가 워크플로 실패가 되지 않는다: 스위트 단계는 continue-on-error, 결과는 출력으로 넘긴다.
  jcheck ci-periodic "$QJ" '[.jobs.nightly.steps[] | select(.id == "suite")] | length == 1 and .[0]["continue-on-error"] == true' "nightly 의 suite 단계가 continue-on-error 가 아님"
  jcheck ci-periodic "$QJ" '.jobs.nightly.outputs.result | test("steps\\.result\\.outputs\\.result")' "nightly 가 result 출력을 내지 않음"
  run_of "$QJ" nightly '스위트 결과를 넘긴다'
  for c in 'success ok' 'failure failed'; do
    set -- $c
    : > "$T/n.out"
    OUTCOME=$1 GITHUB_OUTPUT="$T/n.out" bash -e "$R" > /dev/null 2>&1 || fail ci-periodic-nightly "outcome $1 에서 단계가 실패함"
    grep -qx "result=$2" "$T/n.out" || fail ci-periodic-nightly "outcome $1: result=$2 아님($(cat "$T/n.out"))"
  done

  # vuln-scan: 스캐너가 무엇으로 끝나든 단계는 성공하고 result 를 낸다.
  run_of "$QJ" vuln-scan '알려진 취약점을 스캔한다'
  for c in '0 ok' '1 found' '128 ok' '127 error'; do
    set -- $c
    rm -rf "$T/rt" && mkdir -p "$T/rt" && : > "$T/rt/out" && : > "$T/rt/summary"
    (cd "$T/rt" && PATH="$FB:$PATH" RUNNER_TEMP="$T/rt" GITHUB_OUTPUT="$T/rt/out" GITHUB_STEP_SUMMARY="$T/rt/summary" \
      FAKE_HEAD_CODE=$1 bash -e "$R") > /dev/null 2>&1 || fail ci-periodic-scan "종료 코드 $1 에서 단계가 실패함(주기 검사는 실패로 끝나지 않는다)"
    grep -qx "result=$2" "$T/rt/out" || fail ci-periodic-scan "종료 코드 $1: result=$2 아님($(cat "$T/rt/out"))"
  done

  # report: 같은 제목의 열린 이슈가 있으면 댓글, 없으면 새 이슈, 알릴 것이 없으면 gh 를 부르지 않는다.
  run_of "$QJ" report '이슈로 알린다'
  rep() {  # rep <SCAN_JOB> <SCAN_RESULT> <NIGHTLY_JOB> <열린 이슈 JSON> [NIGHTLY_RESULT]
    : > "$T/gh.log"
    PATH="$FB:$PATH" FAKE_LOG="$T/gh.log" FAKE_GH_ISSUES=$4 REPO=o/r RUN_URL=https://x/run \
      SCAN_JOB=$1 SCAN_RESULT=$2 NIGHTLY_JOB=$3 NIGHTLY_RESULT=${5:-} bash -e "$R" > /dev/null 2>&1 || fail ci-periodic-report "$*: 실패로 끝남"
  }
  VT='[waypoint-ci] 주기 검사: 취약점 스캔'
  NT='[waypoint-ci] 주기 검사: 야간 스위트'
  rep success found skipped '[]'
  [ "$(grep -c '^gh issue create' "$T/gh.log")" = 1 ] && grep -qF -- "--title $VT" "$T/gh.log" \
    || fail ci-periodic-report "발견했는데 이슈를 만들지 않음: $(cat "$T/gh.log")"
  rep success found skipped "[{\"number\":7,\"title\":\"$VT\"},{\"number\":8,\"title\":\"다른 이슈\"}]"
  grep -q '^gh issue comment 7' "$T/gh.log" || fail ci-periodic-report "열린 이슈에 댓글을 달지 않음: $(cat "$T/gh.log")"
  grep -q '^gh issue create' "$T/gh.log" && fail ci-periodic-report "열린 이슈가 있는데 새 이슈를 만듦"
  rep success ok skipped '[]'
  grep -q '^gh issue' "$T/gh.log" && fail ci-periodic-report "알릴 것이 없는데 gh 를 부름: $(cat "$T/gh.log")"
  rep skipped '' skipped '[]'
  grep -q '^gh issue' "$T/gh.log" && fail ci-periodic-report "스캔이 건너뛰어졌는데 gh 를 부름"
  rep failure '' skipped '[]'
  grep -qF -- "--title $VT" "$T/gh.log" || fail ci-periodic-report "스캔 잡이 실패했는데 이슈를 만들지 않음"
  rep success ok failure '[]'
  grep -qF -- "--title $NT" "$T/gh.log" || fail ci-periodic-report "야간 잡이 실패했는데 이슈를 만들지 않음"
  rep success ok success '[]' failed
  grep -qF -- "--title $NT" "$T/gh.log" || fail ci-periodic-report "야간 스위트가 실패(result=failed)했는데 이슈를 만들지 않음"
  rep success ok success '[]' ok
  grep -q '^gh issue' "$T/gh.log" && fail ci-periodic-report "야간 스위트가 통과했는데 gh 를 부름"
fi

# ---- ci-guard: 출시 확인 템플릿 ----
G="$C/release-guard.yml"
if [ ! -f "$G" ]; then
  fail ci-guard "$G 없음"
elif [ "$HAVE_YAML" = 1 ]; then
  GJ="$T/guard.json"
  y2j "$G" > "$GJ" || fail ci-guard "YAML을 읽지 못함"
  jcheck ci-guard "$GJ" '(.on | keys) == ["workflow_call"]' "트리거가 workflow_call 이 아님"
  jcheck ci-guard "$GJ" '.permissions == {"contents": "read"}' "최상단 permissions 가 contents: read 하나가 아님"
  jcheck ci-guard "$GJ" '.jobs.guard.permissions == {"contents": "read", "checks": "read"}' "guard 의 permissions 가 contents·checks read 가 아님"
  jcheck ci-guard "$GJ" '[.jobs[] | select(has("timeout-minutes") | not)] | length == 0' "timeout-minutes 가 없는 잡이 있음"

  run_of "$GJ" guard '기본 브랜치에 있고 ci-ok 를 통과한 커밋인지 확인한다'
  d="$T/guard"
  git init -q -b master "$d"
  (
    cd "$d" || exit 1
    echo a > a && git add a && git commit -q -m on-master
    git update-ref refs/remotes/origin/master master
    git checkout -q -b side && echo s > s && git add s && git commit -q -m side
  )
  ON=$(git -C "$d" rev-parse master)
  OFF=$(git -C "$d" rev-parse side)
  cr() {  # cr <conclusion@completed_at>...: check-runs 응답을 만든다.
    for x in "$@"; do printf '%s\n' "$x"; done \
      | jq -Rn '{total_count: 0, check_runs: [inputs | split("@") | {name: "ci-ok", status: "completed", conclusion: .[0], completed_at: .[1]}]}' -c
  }
  grd() {  # grd <SHA> <check-runs JSON>
    out=$(cd "$d" && PATH="$FB:$PATH" SHA=$1 DEFAULT_BRANCH=master REPO=o/r FAKE_GH_API=$2 bash -e "$R" 2>&1); code=$?
  }
  grd "$ON" "$(cr success@2026-12-01T01:00:00Z)"
  [ "$code" -eq 0 ] || fail ci-guard-run "기본 브랜치·ci-ok 통과인데 실패: $out"
  grd "$OFF" "$(cr success@2026-12-01T01:00:00Z)"
  [ "$code" -ne 0 ] || fail ci-guard-run "기본 브랜치에 없는 커밋인데 통과"
  printf '%s\n' "$out" | grep -qF '기본 브랜치' || fail ci-guard-run "기본 브랜치에 없다는 안내 없음: $out"
  # 가장 늦게 끝난 것을 가운데에 두어, 응답의 첫 항목이나 마지막 항목을 믿는 구현을 잡는다.
  grd "$ON" "$(cr success@2026-12-01T01:00:00Z failure@2026-12-01T03:00:00Z success@2026-12-01T02:00:00Z)"
  [ "$code" -ne 0 ] || fail ci-guard-run "가장 늦게 끝난 ci-ok 가 failure 인데 통과(응답 순서를 믿음)"
  grd "$ON" "$(cr failure@2026-12-01T01:00:00Z success@2026-12-01T03:00:00Z failure@2026-12-01T02:00:00Z)"
  [ "$code" -eq 0 ] || fail ci-guard-run "가장 늦게 끝난 ci-ok 가 success 인데 실패: $out"
  grd "$ON" '{"total_count":0,"check_runs":[]}'
  [ "$code" -ne 0 ] || fail ci-guard-run "ci-ok 가 없는데 통과"
  printf '%s\n' "$out" | grep -qF 'push' || fail ci-guard-run "ci-ok 가 없을 때 push 트리거 안내 없음: $out"
fi

if [ "$fails" -gt 0 ]; then
  echo "$fails failed"
  exit 1
fi
echo "all passed"
