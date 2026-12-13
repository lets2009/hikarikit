#!/bin/sh
# JP Hikari Kit Rust 版のビルドとテスト（外部クレートなし）
#   ./build.sh        整形の確認・clippy（あれば）・テスト
# 必要: Rust 1.70 以上（cargo）。標準ライブラリだけを使うので依存の取得は要らない。
#   cargo を PATH に通すか、RUSTUP_HOME・CARGO_HOME を環境変数で指定する。
set -eu
cd "$(dirname "$0")"

if [ -n "${CARGO_HOME:-}" ]; then
  PATH="$CARGO_HOME/bin:$PATH"
  export PATH
fi
CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-"$(pwd)/target"}
export CARGO_TARGET_DIR
HIKARIKIT_VECTORS=${HIKARIKIT_VECTORS:-"$(pwd)/../tests/vectors"}
export HIKARIKIT_VECTORS

# 警告はエラーとして扱う
RUSTFLAGS="${RUSTFLAGS:-} -D warnings"
export RUSTFLAGS

if cargo clippy --version >/dev/null 2>&1; then
  cargo clippy --all-targets -- -D warnings
else
  echo "（clippy が無いので省略します）"
fi
cargo test
echo "Rust 版のテストが合格しました"
