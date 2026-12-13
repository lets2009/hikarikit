#!/bin/sh
# JP Hikari Kit Python 版：依存の取得（なし）→ テスト。
# 使い方: ./build.sh            （python3 を使う）
#         PYTHON=/usr/bin/python3 ./build.sh   （使う Python を指定する）
# 正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）。
set -eu
cd "$(dirname "$0")"

PYTHON="${PYTHON:-python3}"

# 実行時の外部ライブラリは使わないので、取得するものはない。Python の版だけ確かめる。
"$PYTHON" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' || {
    echo "Python 3.9 以上が必要です: $("$PYTHON" --version 2>&1)" >&2
    exit 1
}
echo "== $("$PYTHON" --version 2>&1)"

# 構文の読み込み確認（キャッシュはコミットしない）
# （hikarikit/ の下にあるモジュールだけを調べる。組み立てツールで一部だけ取り出した場合にも通る）
PYTHONDONTWRITEBYTECODE=1 "$PYTHON" -c '
import importlib, os
for n in sorted(os.listdir("hikarikit")):
    if os.path.isfile(os.path.join("hikarikit", n, "__init__.py")):
        importlib.import_module("hikarikit." + n)
        print("  import hikarikit." + n)
'

echo "== テスト（unittest）"
PYTHONDONTWRITEBYTECODE=1 "$PYTHON" -m unittest -v
