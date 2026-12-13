#!/bin/sh
# JP Hikari Kit PHP 版のテスト
#   ./build.sh     composer install（dev）→ PHPUnit 実行
# 必要: PHP 7.4 以上と composer（COMPOSER / PHP でパスを指定できる）
#   正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）
set -eu
cd "$(dirname "$0")"
PHP=${PHP:-php}
COMPOSER=${COMPOSER:-composer}
"$COMPOSER" install --no-interaction --prefer-dist
"$PHP" vendor/bin/phpunit
