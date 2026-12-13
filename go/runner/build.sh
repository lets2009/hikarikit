#!/bin/sh
# JP Hikari Kit Go 版の実行役のビルド。go/ の中でも go/runner/ の中でも、書き出したフォルダの中でも動く。
#   sh runner/build.sh   →  runner/bin/hikarikit-runner
# go/ にあるパッケージ（フォルダ名 <m>）に対応する runner/mod_<m>.go だけを集めてビルドする（組み立てで外されたモジュールは入らない）。
# 外部ライブラリ不要。Go 1.21 以上。go を PATH に通しておくこと。
set -eu
cd "$(dirname "$0")/.."

GOFLAGS=${GOFLAGS:--mod=mod}
export GOFLAGS

files="./runner/main.go"
for f in runner/mod_*.go; do
  m=${f#runner/mod_}
  m=${m%.go}
  if [ -d "$m" ]; then
    files="$files ./$f"
  fi
done
mkdir -p runner/bin
# shellcheck disable=SC2086
go build -tags hikarikitrunner -o runner/bin/hikarikit-runner $files
