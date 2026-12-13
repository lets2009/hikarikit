#!/bin/sh
# JP Hikari Kit Rust 版の実行役（hikarikit-runner）をビルドする。rust/ のフォルダから `sh runner/build.sh`。
# 出力: $CARGO_TARGET_DIR/release/hikarikit-runner（既定は rust/target/release/hikarikit-runner）
set -eu
cd "$(dirname "$0")/.."

if [ -n "${CARGO_HOME:-}" ]; then
  PATH="$CARGO_HOME/bin:$PATH"
  export PATH
fi
CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-"$(pwd)/target"}
export CARGO_TARGET_DIR

cargo build --release --quiet --bin hikarikit-runner
