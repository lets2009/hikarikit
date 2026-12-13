#!/bin/sh
# JP Hikari Kit Swift 版のビルドとテスト（外部ライブラリなし）
#   ./build.sh        ビルドして swift test を流す（正解表は ../tests/vectors を読む）
# 必要: Swift 5.9 以上（swift コマンド）。正解表の場所は環境変数 HIKARIKIT_VECTORS で変えられる。
set -eu
cd "$(dirname "$0")"
SWIFT=${SWIFT:-swift}
HIKARIKIT_VECTORS=${HIKARIKIT_VECTORS:-../tests/vectors}
export HIKARIKIT_VECTORS

"$SWIFT" build
"$SWIFT" test
echo "Swift 版のテストに合格しました"
