#!/bin/sh
# 実行役をビルドする（build/hikarikit-runner ができる）。dart は PATH か環境変数 DART で指す。
set -e
cd "$(dirname "$0")/.."
if [ -z "$DART" ]; then
  if command -v dart >/dev/null 2>&1; then
    DART=dart
  else
    echo "dart が見つかりません（PATH に通すか、環境変数 DART で指定してください）" >&2
    exit 1
  fi
fi
"$DART" pub get >/dev/null
mkdir -p build
"$DART" compile exe runner/runner.dart -o build/hikarikit-runner >/dev/null
