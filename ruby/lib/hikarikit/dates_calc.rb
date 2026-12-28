# frozen_string_literal: true

require_relative 'dates_calc/error_codes'
require_relative 'com_error_codes'
require_relative 'dates'
require_relative 'dates_calc/core'
require_relative 'dates_calc/date_calc'

module HikariKit
  # 日付の計算モジュール：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
  # 日付モジュール（HikariKit::Dates）に依存する（エラーの型・祝日）。仕様は docs/dates-ext.md。
  #
  #   C = HikariKit::DatesCalc::DateCalc
  #   C.add_months(Date.new(2026, 1, 31), 1)          # => 2026-02-28
  #   C.fiscal_year(Date.new(2027, 3, 31))            # => 2026
  module DatesCalc
  end
end
