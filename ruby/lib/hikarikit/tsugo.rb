# frozen_string_literal: true

require_relative 'tsugo/error_codes'
require_relative 'com_error_codes'
require_relative 'nayose'
require_relative 'tsugo/error'
require_relative 'tsugo/match'
require_relative 'tsugo/combination'

module HikariKit
  # 突合モジュール（第 1 段）。2 つの表を突き合わせる・合算が合う組み合わせを探す。仕様は ../../../説明書_突合モジュール.md。
  # 名寄せモジュールに依存する。浮動小数点は使わない。
  #
  #   rows = HikariKit::Tsugo::Match.reconcile(invoices, payments, 'key=1:1;cmp=3:3:amount:0,4:4:date:5')
  #   HikariKit::Tsugo::Match.summary(rows)                              # => "MATCH 1|DIFF 1|LEFT 1|RIGHT 1|BAD 0"
  #   HikariKit::Tsugo::Combination.find([3000, 5000, 2000, 7000], 17_000) # => [1, 2, 3, 4]
  module Tsugo
  end
end
