#!/bin/sh
# JP Hikari Kit Java 版のビルドとテスト（Maven / Gradle 不要）
#   ./build.sh        コンパイル・テスト・jar 作成
# 必要: JDK 8 以上（javac / jar）。テストには lib/ の JUnit を使う。
set -eu
cd "$(dirname "$0")"
JAVAC=${JAVAC:-javac}
JAVA=${JAVA:-java}
JAR=${JAR:-jar}
JUNIT=lib/junit-platform-console-standalone-1.11.3.jar

rm -rf build
mkdir -p build/classes build/test-classes

# 本体は Java 8 で動くようにコンパイルする
# --release は JDK 9 から。JDK 8 の javac では -source/-target で Java 8 向けにする
if "$JAVAC" -version 2>&1 | grep -q 'javac 1\.8'; then RELEASE8="-source 8 -target 8"; else RELEASE8="--release 8"; fi
"$JAVAC" $RELEASE8 -encoding UTF-8 -Xlint:all,-options -Werror -d build/classes \
  $(find src/main/java -name '*.java')
# 実行役（runner/）もコンパイルして、拡充の新しいモジュールの正解表を実行役の入口から全件照合する
mkdir -p build/runner-classes
if [ -f runner/sources.sh ]; then
  "$JAVAC" $RELEASE8 -encoding UTF-8 -Xlint:all,-options -Werror -cp build/classes -d build/runner-classes \
    $(cd runner && sh ./sources.sh | sed "s|^|runner/|")
fi
"$JAVAC" -encoding UTF-8 -cp build/classes:build/runner-classes:$JUNIT -d build/test-classes \
  $(find src/test/java -name '*.java')

"$JAVA" -Dhikarikit.vectors=../tests/vectors -jar $JUNIT execute \
  --class-path build/classes:build/runner-classes:build/test-classes --scan-class-path \
  --details=tree --disable-banner

"$JAR" cf build/hikarikit-date.jar -C build/classes .
echo "build/hikarikit-date.jar を作りました"
