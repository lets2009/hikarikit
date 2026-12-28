# frozen_string_literal: true

# 基本の統計（件数・合計・平均・中央値・最頻値・分位・分散・標準偏差・共分散・加重平均・平方根・端数処理）。
#
# 小数は文字列（``12.345`` の形）で受け渡し、浮動小数点を使わない。仕様は ``docs/analytics.md``・``docs/analytics-design.md``。

require_relative 'stats/error_codes'
require_relative 'com_error_codes'
require_relative 'stats/basic'

module HikariKit
  module Stats
    Stats = BasicLib::Stats
  end
end
