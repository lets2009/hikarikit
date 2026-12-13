#!/bin/sh
# JP Hikari Kit Perl 版のテスト
#   ./build.sh     テストを流す（prove -l t）
# 必要: Perl 5.16 以上（コアモジュールだけ。取得する依存はありません）
#   正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）
set -eu
cd "$(dirname "$0")"
PERL=${PERL:-perl}
PROVE=${PROVE:-prove}
"$PERL" -v | sed -n 2p
"$PROVE" -l t
