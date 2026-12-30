# frozen_string_literal: true

require_relative 'migrate/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'dates'
require_relative 'dates_calc'
require_relative 'dates_text'
require_relative 'nayose'
require_relative 'number'
require_relative 'text'
require_relative 'migrate/core'
require_relative 'migrate/value'
require_relative 'migrate/convert'

module HikariKit
  # データ移行・変換モジュール: 項目の値の変換（空・真偽・数のゆれ・桁数・文字数）と、定義の表による一括変換。
  # 依存: Bizcore・DatesText（日付の読み書き）・既存の Text・Nayose・Number・Dates。仕様は 説明書_データ移行モジュール.md。
  # Migrate::Core は codemap・reconcile_totals・delta・validate が使う内部の部品（内部 API）。
  module Migrate
  end
end
