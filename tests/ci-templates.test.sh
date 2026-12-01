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

if [ "$fails" -gt 0 ]; then
  echo "$fails failed"
  exit 1
fi
echo "all passed"
