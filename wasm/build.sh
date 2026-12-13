#!/bin/sh
# JP Hikari Kit WebAssembly 版のビルドとテスト
#   ./build.sh          .wasm のビルド → JavaScript の書き出し → テスト（node:test）→ 実行役の適合テスト
#   ./build.sh --no-test  ビルドだけ
# 必要: Rust（wasm32-unknown-unknown）・Python 3・Node 18 以上。外部クレート・npm の依存はなし。
set -eu
cd "$(dirname "$0")"
if [ -n "${CARGO_HOME:-}" ]; then
  PATH="$CARGO_HOME/bin:$PATH"
  export PATH
fi
: "${HIKARIKIT_VECTORS:=$(pwd)/../tests/vectors}"
export HIKARIKIT_VECTORS

rustup target add wasm32-unknown-unknown >/dev/null 2>&1 || true
cargo build --release --target wasm32-unknown-unknown
mkdir -p dist
cp target/wasm32-unknown-unknown/release/hikarikit_wasm.wasm dist/hikarikit.wasm
python3 tools/gen_js.py
echo "hikarikit.wasm: $(wc -c < dist/hikarikit.wasm | tr -d ' ') バイト"

if [ "${1:-}" = "--no-test" ]; then exit 0; fi
node --test test/
# ESM・CommonJS の両方から読み込めるか（test/ の中のテストに含む）
# 実行役の適合テスト: 全モジュールが入っているときだけ --strict（一部のモジュールだけ書き出したときは、持たない関数は飛ばす）
if [ -f ../tools/runner_conformance.py ]; then
  STRICT=--strict
  [ "$(grep -c '^mod m_' ../rust/runner/main.rs)" = 62 ] || STRICT=
  python3 ../tools/runner_conformance.py $STRICT -- node runner/runner.mjs
fi
echo "== JP Hikari Kit (WebAssembly): すべて合格 =="
