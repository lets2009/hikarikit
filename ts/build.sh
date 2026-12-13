#!/bin/sh
# JP Hikari Kit TypeScript 版のビルドとテスト
#   ./build.sh        依存（typescript）の取得 → ESM・CommonJS・型定義のビルド → テスト
# 必要: Node 18 以上と npm。テストの正解表は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）から読む。
set -eu
cd "$(dirname "$0")"
# nodenv 等が無い環境のために、nodebrew の node を探す（PATH に既にあればそれを使う）
if ! command -v node >/dev/null 2>&1 && [ -d "$HOME/.nodebrew/current/bin" ]; then
  PATH="$HOME/.nodebrew/current/bin:$PATH"
  export PATH
fi
: "${HIKARIKIT_VECTORS:=../tests/vectors}"
export HIKARIKIT_VECTORS

if [ ! -x node_modules/.bin/tsc ]; then
  npm install --no-audit --no-fund
fi

rm -rf dist
npm run build
npm run build:test
# 正解表の全件照合（コンパイル後の JS を、dist/esm に対して流す）
node --test dist/test/*.test.js
# ESM と CommonJS の両方で読み込めるか
node test/smoke-modules.mjs
node test/smoke-modules.cjs
# 全モジュールの動作確認（組み立てツールで一部だけ取り出した場合は入っていない）
for f in test/smoke.mjs test/smoke.cjs; do
  if [ -f "$f" ]; then node "$f"; fi
done
echo "== JP Hikari Kit (TypeScript): すべて合格 =="
