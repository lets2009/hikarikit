#!/bin/sh
# JP Hikari Kit Go 版のビルドとテスト（外部ライブラリ不要）
#   ./build.sh        書式の検査（gofmt・go vet）→ ビルド → 正解表の全件照合を含むテスト
# 必要: Go 1.21 以上。go を PATH に通しておくこと。
# 正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）。
set -eu
cd "$(dirname "$0")"

GOFLAGS=${GOFLAGS:--mod=mod}
export GOFLAGS
HIKARIKIT_VECTORS=${HIKARIKIT_VECTORS:-$(pwd)/../tests/vectors}
export HIKARIKIT_VECTORS

unformatted=$(gofmt -l .)
if [ -n "$unformatted" ]; then
  echo "gofmt の指摘があります:" >&2
  echo "$unformatted" >&2
  exit 1
fi
go vet ./...
go build ./...
go test -count=1 ./...
echo "Go 版のテストに合格しました"
