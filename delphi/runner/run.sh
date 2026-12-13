#!/bin/sh
# JP Hikari Kit Delphi 版の実行役の起動（標準入出力で取り決めどおりにやり取りする）。
# build.sh がネイティブで作ったときはそのまま、Docker で作った Linux 版のときは Docker の中で動かす。
cd "$(dirname "$0")"
if [ ! -f build/mode ]; then
  echo "先に sh runner/build.sh でビルドしてください" >&2
  exit 1
fi
if [ "$(cat build/mode)" = "native" ]; then
  exec build/hikarikit-runner
fi
exec docker run -i --rm -v "$(pwd)/build:/r:ro" hikarikit-fpc:bookworm /r/hikarikit-runner
