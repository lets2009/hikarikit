# frozen_string_literal: true

# JP Hikari Kit（Ruby 版）。日本の業務でよく使う定番の処理を、標準ライブラリだけでまとめたもの。
#
#   require 'hikarikit'
#   HikariKit::Dates::Wareki.format(Date.new(2026, 12, 9))        # => "令和8年12月9日"
#   HikariKit::Text::Zengin.to_zengin('ヤマダ タロウ')              # => "ﾔﾏﾀﾞ ﾀﾛｳ"
#   HikariKit::Number::CheckDigits.valid_my_number?('123456789018')
module HikariKit
  # バージョン（リポジトリ直下の VERSION と同じ値にそろえる）
  VERSION = '1.0.0'
end

require_relative 'hikarikit/com_error_codes'
require_relative 'hikarikit/error_coded'
require_relative 'hikarikit/dates'
require_relative 'hikarikit/text'
require_relative 'hikarikit/number'
require_relative 'hikarikit/money'
require_relative 'hikarikit/nayose'
require_relative 'hikarikit/doitsu'
require_relative 'hikarikit/tsugo'
require_relative 'hikarikit/dates_calc'
require_relative 'hikarikit/dates_text'
require_relative 'hikarikit/dates_calendar'
require_relative 'hikarikit/bizcore'
require_relative 'hikarikit/time'
require_relative 'hikarikit/dates_terms'
require_relative 'hikarikit/dates_terms'
require_relative 'hikarikit/encoding'
require_relative 'hikarikit/text_check'
require_relative 'hikarikit/fixed'
require_relative 'hikarikit/csv'
require_relative 'hikarikit/numtext'
require_relative 'hikarikit/allocate'
require_relative 'hikarikit/decimal_format'
require_relative 'hikarikit/migrate'
require_relative 'hikarikit/codemap'
require_relative 'hikarikit/delta'
require_relative 'hikarikit/stats'
require_relative 'hikarikit/ranking'
require_relative 'hikarikit/aggregate'
require_relative 'hikarikit/ratio'
require_relative 'hikarikit/tree'
require_relative 'hikarikit/hiercode'
require_relative 'hikarikit/report'
require_relative 'hikarikit/reconcile_totals'
require_relative 'hikarikit/validate'
