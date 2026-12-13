#!/bin/sh
# JP Hikari Kit C# 版のビルドとテスト
#   ./build.sh     ビルド・テスト・DLL 作成（build/ に出力）
# 必要: .NET SDK 8 以上（DOTNET でパスを指定できる）
set -eu
cd "$(dirname "$0")"
DOTNET=${DOTNET:-dotnet}
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1
# あるモジュールだけを対象にする（組み立てツールで一部だけ取り出した場合にも通る）
for t in tests/HikariKit.*.Tests; do
  [ -d "$t" ] && "$DOTNET" test "$t" -c Release --logger "console;verbosity=normal"
done
LIST=""
for s in src/HikariKit.*; do
  [ -d "$s" ] || continue
  "$DOTNET" build "$s" -c Release -o build
  LIST="${LIST:+$LIST・}build/$(basename "$s").dll"
done
echo "$LIST を作りました（netstandard2.0）"
