# frozen_string_literal: true

require_relative 'allocate/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'money'
require_relative 'allocate/util'
require_relative 'allocate/average'
require_relative 'allocate/price'
require_relative 'allocate/split'

module HikariKit
  # 按分・単価・掛け率・加重平均の単価（allocate）。設計書 docs/allocate-design.md・説明書 docs/allocate.md。
  #
  # * Split … 比率の按分・均等割り・値引きの配分（discount_shares）・消費税の明細への戻し
  # * Price … 単価×数量・掛け率・値引き・利益率⇔値入率・原価から売価
  # * Average … 加重平均の単価・移動平均法・総平均法
  #
  # 依存: Bizcore（端数処理・小数・エラー）・Money（消費税 Tax.tax_of_net）。
  module Allocate
  end
end
