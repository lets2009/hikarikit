# frozen_string_literal: true

# 比率・伸び率（割合・構成比・最大剰余法・伸び率・達成率・寄与度・前年比・移動平均・累計・指数）。
#
# 仕様は ``docs/analytics.md``・``docs/analytics-design.md``。依存: ``hikarikit.stats``（小数の部品）。

require_relative 'ratio/error_codes'
require_relative 'com_error_codes'
require_relative 'ratio/rate'

module HikariKit
  module Ratio
    Rate = RateLib::Rate
    Series = RateLib::Series
  end
end
