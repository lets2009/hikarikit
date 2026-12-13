#!/bin/sh
# JP Hikari Kit Java 版の実行役（runner）のビルド。JDK 8 以上（javac）が必要。
#   sh runner/build.sh        → runner/build/classes にクラスを作る
#   起動: java -cp runner/build/classes com.mileagetechno.hikarikit.runner.Runner
# src/main/java に無いモジュールの実行役（XxxFns.java）はビルドに入れない
# （組み立てで一部のモジュールだけ書き出したフォルダでも動く）。
set -eu
cd "$(dirname "$0")"
JAVAC=${JAVAC:-javac}

rm -rf build
mkdir -p build/classes
{
  find ../src/main/java -name '*.java'
  sh ./sources.sh
} > build/sources.txt
# --release は JDK 9 から。JDK 8 の javac では -source/-target で Java 8 向けにする
if "$JAVAC" -version 2>&1 | grep -q 'javac 1\.8'; then RELEASE8="-source 8 -target 8"; else RELEASE8="--release 8"; fi
"$JAVAC" $RELEASE8 -encoding UTF-8 -Xlint:all,-options -Werror -d build/classes @build/sources.txt
echo "実行役を build/classes に作りました"
