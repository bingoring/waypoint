#!/bin/sh
# scripts/check: 서비스 없이 도는 빠른 검사(포맷, 린트, 타입, 단위 테스트, 빌드)만 담는다.
# DB 통합 테스트, E2E, 이미지 빌드는 넣지 않는다. 같은 레포에서 작업 둘이 동시에 돌아도 부딪치지 않아야 한다.
# CI는 이 파일을 부르지 않는다. 관문은 .github/workflows/ 의 워크플로에 따로 적는다(waypoint:ci 「검사 명령」).
set -eu

cd "$(dirname "$0")/.."

passed=0

# step <이름> <명령...>: 이름을 찍고 명령을 돌린다. 실패하면 거기서 멈춘다.
step() {
  name=$1
  shift
  echo "==> $name"
  if "$@"; then
    passed=$((passed + 1))
  else
    echo "scripts/check: $name 실패 (${passed}단계 통과 뒤)"
    exit 1
  fi
}

# 블록마다 검사를 한 줄씩 적는다. 레포에 태스크 실행기(melos, pnpm 스크립트, Makefile)가 있으면 그것을 부른다.
# >>> 검사 >>>
# step 포맷 dart format --output=none --set-exit-if-changed .
# step 분석 flutter analyze
# step 타입 npx tsc --noEmit
# step 린트 go vet ./...
# step 빌드 swift build -Xswiftc -warnings-as-errors
# <<< 검사 <<<

if [ "$passed" -eq 0 ]; then
  echo "scripts/check: 검사가 하나도 없다"
  exit 1
fi
echo "scripts/check: ${passed}단계 통과"
