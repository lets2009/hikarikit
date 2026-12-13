#!/bin/sh
# JP Hikari Kit Kotlin 版の実行役（runner）のビルド。JDK 8 以上と kotlinc 1.9 以上が必要。
#   sh runner/build.sh        → runner/build/classes にクラス、runner/build/kotlin-stdlib.jar を作る
#   起動: java -cp runner/build/classes:runner/build/kotlin-stdlib.jar com.mileagetechno.hikarikit.runner.Runner
# src/main/kotlin に無いモジュールの実行役（XxxFns.kt）はビルドに入れない
# （組み立てで一部のモジュールだけ書き出したフォルダでも動く）。
set -eu
cd "$(dirname "$0")"

# --- JDK（PATH に java が無ければ Homebrew の OpenJDK を探す） ---
if ! java -version >/dev/null 2>&1; then
  for j in /opt/homebrew/opt/openjdk@21 /opt/homebrew/opt/openjdk /usr/local/opt/openjdk; do
    if [ -x "$j/bin/java" ]; then JAVA_HOME=$j; export JAVA_HOME; PATH="$j/bin:$PATH"; export PATH; break; fi
  done
fi
command -v java >/dev/null 2>&1 || { echo "java が見つかりません（JDK 8 以上を入れてください）" >&2; exit 1; }

# --- kotlinc ---
KOTLIN_HOME=${KOTLIN_HOME:-}
if [ -z "${KOTLINC:-}" ]; then
  if [ -x "$KOTLIN_HOME/bin/kotlinc" ]; then KOTLINC=$KOTLIN_HOME/bin/kotlinc
  elif command -v kotlinc >/dev/null 2>&1; then KOTLINC=$(command -v kotlinc); KOTLIN_HOME=$(dirname "$(dirname "$(readlink -f "$KOTLINC" 2>/dev/null || echo "$KOTLINC")")")
  else
    echo "kotlinc が見つかりません。kotlin/README.md の「kotlinc の用意」を見てください。" >&2; exit 1
  fi
fi
# kotlinc 1.9 は既定のヒープでは足りないことがある（本体のビルドと同じ）。利用者が JAVA_OPTS に -Xmx を指定していればそれを使う。
case "${JAVA_OPTS:-}" in *-Xmx*) ;; *) JAVA_OPTS="${JAVA_OPTS:-} -Xmx3g"; export JAVA_OPTS ;; esac
STDLIB=$KOTLIN_HOME/lib/kotlin-stdlib.jar

rm -rf build
mkdir -p build/classes
{
  find ../src/main/kotlin -name '*.kt' | sort
  sh ./sources.sh
} > build/sources.txt
"$KOTLINC" -jvm-target 1.8 -no-stdlib -cp "$STDLIB" -d build/classes @build/sources.txt
cp "$STDLIB" build/kotlin-stdlib.jar
echo "実行役を build/classes に作りました"
