#!/bin/sh
# JP Hikari Kit Kotlin 版のビルドとテスト（Gradle / Maven 不要）
#   ./build.sh            コンパイル → テスト → jar 作成
#   KOTLINC=...           kotlinc の場所（既定は下記の順に探す）
# 必要: JDK 8 以上、kotlinc 1.9 以上（動作確認は Kotlin 2.5.0 / JDK 21）。
# kotlinc が無ければ README の手順で用意する。
#
# モジュールの足し方: src/main/kotlin/com/mileagetechno/hikarikit/<モジュール>/ に .kt を置き、
# src/test/kotlin/com/mileagetechno/hikarikit/<モジュール>/ にテストを置くだけ（ファイルは find で全部拾う）。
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
    echo "kotlinc が見つかりません。README の「kotlinc の用意」を見てください。" >&2; exit 1
  fi
fi
# kotlinc 1.9 は本体の全ファイルを一度に解析するので、既定のヒープ（搭載メモリの 1/4）では足りないことがある。
# 利用者が JAVA_OPTS に -Xmx を指定していればそれを使う。
case "${JAVA_OPTS:-}" in *-Xmx*) ;; *) JAVA_OPTS="${JAVA_OPTS:-} -Xmx3g"; export JAVA_OPTS ;; esac
STDLIB=$KOTLIN_HOME/lib/kotlin-stdlib.jar
JUNIT=../java/lib/junit-platform-console-standalone-1.11.3.jar
VECTORS=${HIKARIKIT_VECTORS:-../tests/vectors}

rm -rf build
mkdir -p build/classes build/test-classes

# 本体は JVM 8 向け。警告もエラー扱い
"$KOTLINC" -jvm-target 1.8 -Werror -no-stdlib -cp "$STDLIB" -d build/classes \
  $(find src/main/kotlin -name '*.kt' | sort)
# 実行役（runner/）もコンパイルして、拡充の新しいモジュールの正解表を実行役の入口から全件照合する
mkdir -p build/runner-classes
"$KOTLINC" -jvm-target 1.8 -no-stdlib -cp "build/classes:$STDLIB" -d build/runner-classes \
  $(cd runner && sh ./sources.sh | sed "s|^|runner/|")
"$KOTLINC" -jvm-target 1.8 -no-stdlib -cp "build/classes:build/runner-classes:$STDLIB:$JUNIT" -d build/test-classes \
  $(find src/test/kotlin -name '*.kt' | sort)

java -Dhikarikit.vectors="$VECTORS" -jar "$JUNIT" execute \
  --class-path "build/classes:build/runner-classes:build/test-classes:$STDLIB" --scan-class-path \
  --details=tree --disable-banner

jar cf build/hikarikit-kotlin.jar -C build/classes .
echo "build/hikarikit-kotlin.jar を作りました（実行時は kotlin-stdlib.jar も必要）"
