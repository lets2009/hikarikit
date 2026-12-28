# frozen_string_literal: true

# 期間・分類の集計（期間の名前・期間ごとの集計・年齢階級・度数分布・クロス集計・キーごとの集計）。
#
# 仕様は ``docs/analytics.md``・``docs/analytics-design.md``。依存: ``hikarikit.stats``（小数の部品）・``hikarikit.dates_calc``（週・年度・四半期）・
# ``hikarikit.dates_terms``（月度 ``Terms.fiscal_month``）。

require_relative 'aggregate/error_codes'
require_relative 'com_error_codes'
require_relative 'aggregate/aggregate'

module HikariKit
  module Aggregate
    Age = AggregateLib::Age
    Cross = AggregateLib::Cross
    Group = AggregateLib::Group
    Histogram = AggregateLib::Histogram
    Period = AggregateLib::Period
  end
end
