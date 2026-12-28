# frozen_string_literal: true

# 順位・ABC 分析（順位づけ・上位 n 件・百分位順位・偏差値・ABC 分析・パレート）。
#
# 仕様は ``docs/analytics.md``・``docs/analytics-design.md``。依存: ``hikarikit.stats``（小数の部品）。

require_relative 'ranking/error_codes'
require_relative 'com_error_codes'
require_relative 'ranking/rank'

module HikariKit
  module Ranking
    Abc = RankLib::Abc
    Rank = RankLib::Rank
  end
end
