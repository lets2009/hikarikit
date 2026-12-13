#!/bin/sh
# 依存の取得 → 静的解析 → テスト。dart は PATH か環境変数 DART で指す。
# 正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）。
set -e
cd "$(dirname "$0")"
if [ -z "$DART" ]; then
  if command -v dart >/dev/null 2>&1; then
    DART=dart
  else
    echo "dart が見つかりません（PATH に通すか、環境変数 DART で指定してください）" >&2
    exit 1
  fi
fi
"$DART" pub get
"$DART" analyze
"$DART" test
