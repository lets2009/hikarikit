#!/bin/sh
# JP Hikari Kit Delphi（Object Pascal）版のビルドとテスト（Free Pascal で流す）
#   ./build.sh          コンパイル → テスト
#   ./build.sh clean    build/ を消す
# Free Pascal（fpc 3.2 以上）は、次の順に探す。
#   1. 環境変数 FPC が指す実行ファイル
#   2. PATH 上の fpc
#   3. Docker のイメージ hikarikit-fpc:bookworm（無ければ debian:bookworm に fpc を入れて作る。
#      リポジトリは読み取り専用でマウントし、コンテナの中の作業用コピーでビルドする）
# 正解表は HIKARIKIT_VECTORS（既定 ../tests/vectors）から読む。
#
# モジュールの足し方: src/ に HikariKit.<名前>.pas、tests/ に Test<名前>.pas を置き、
# tests/HikariKitTests.dpr の uses に Test<名前> を足す（このスクリプトは変えなくてよい）。
set -eu
cd "$(dirname "$0")"
HERE=$(pwd)
ROOT=$(cd .. && pwd)

if [ "${1:-}" = "clean" ]; then
  rm -rf build
  exit 0
fi

# fpc の共通の引数。-Mdelphi は Delphi 互換モード、-Cr -Co -Ct は範囲・あふれ・スタックの検査
FPCFLAGS="-Mdelphi -Sh- -Cr -Co -Ct -gl -vewn -Fusrc -Futests -Furunner/src -FEbuild -FUbuild/units -obuild/HikariKitTests"

FPCBIN=""
if [ -n "${FPC:-}" ]; then
  FPCBIN=$FPC
elif command -v fpc >/dev/null 2>&1; then
  FPCBIN=$(command -v fpc)
fi

if [ -n "$FPCBIN" ]; then
  "$FPCBIN" -iV | sed 's/^/Free Pascal /'
  rm -rf build
  mkdir -p build/units
  "$FPCBIN" $FPCFLAGS tests/HikariKitTests.dpr
  HIKARIKIT_VECTORS=${HIKARIKIT_VECTORS:-$ROOT/tests/vectors} build/HikariKitTests
  exit $?
fi

# Docker で流す
command -v docker >/dev/null 2>&1 || { echo "Free Pascal も Docker も見つかりません" >&2; exit 1; }
IMAGE=hikarikit-fpc:bookworm
if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  echo "Docker イメージ $IMAGE を作ります（debian:bookworm に fpc を入れる）"
  printf 'FROM debian:bookworm\nRUN apt-get update && apt-get install -y --no-install-recommends fpc && rm -rf /var/lib/apt/lists/*\n' \
    | docker build -q -t "$IMAGE" -
fi
docker run --rm -v "$ROOT:/src:ro" -e HIKARIKIT_VECTORS=/src/tests/vectors "$IMAGE" sh -c '
  set -eu
  mkdir -p /work && cp -R /src/delphi /work/delphi && cd /work/delphi
  rm -rf build && mkdir -p build/units
  fpc -iV | sed "s/^/Free Pascal /"
  fpc '"$FPCFLAGS"' tests/HikariKitTests.dpr
  build/HikariKitTests
'
