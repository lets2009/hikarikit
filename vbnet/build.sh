#!/bin/sh
# JP Hikari Kit VB.NET 版のビルドとテスト
#   ./build.sh     全モジュールのテスト → DLL 作成（build/ に出力）
# 必要: .NET SDK 8 以上（DOTNET でパスを指定できる。例: DOTNET=/path/to/dotnet）
#
# モジュールを足すときは、src/HikariKit.<名前>/ と tests/HikariKit.<名前>.Tests/ を作るだけ
# （あるものだけを対象にする。組み立てツールで一部のモジュールだけ取り出した場合にも通る）。
set -eu
cd "$(dirname "$0")"
MODULES=$(for d in src/HikariKit.*; do [ -d "$d" ] && basename "$d" | sed 's/^HikariKit\.//'; done | tr '\n' ' ')

DOTNET=${DOTNET:-dotnet}
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
# テストのあるモジュールだけ流す（内部の bizcore・jichitai にはテストが無い。それぞれ使うモジュールのテストが通して確かめる）
# （エラー番号を横断で確かめる tests/HikariKit.ErrorCodes.Tests も、全分野を選んだときだけ入るのでここで一緒に流れる）
for t in tests/HikariKit.*.Tests; do
  [ -d "$t" ] && "$DOTNET" test "$t" -c Release --logger "console;verbosity=normal"
done
LIST=""
for m in $MODULES; do
  "$DOTNET" build "src/HikariKit.$m" -c Release -o build
  LIST="${LIST:+$LIST・}build/HikariKit.$m.dll"
done
echo "$LIST を作りました（netstandard2.0）"
