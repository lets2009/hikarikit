#!/bin/sh
# JP Hikari Kit Ruby 版のビルド（依存の取得 → テスト）。
# 実行時の外部ライブラリは使わず、テストも標準の minitest なので、取得するものは無い。
# 正解表の場所は環境変数 HIKARIKIT_VECTORS（無ければ ../tests/vectors）。
set -eu
cd "$(dirname "$0")"

echo "== ruby: $(ruby -v)"
echo "== 依存の取得: 不要（標準ライブラリと minitest だけ）"

echo "== gemspec の確認"
ruby -e 'spec = Gem::Specification.load("hikarikit.gemspec"); abort("cannot load gemspec") unless spec; puts "#{spec.name} #{spec.version}"'

echo "== テスト"
ruby -Ilib -Itest -e 'Dir["test/test_*.rb"].sort.each { |f| require File.expand_path(f) }'
