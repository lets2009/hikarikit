# frozen_string_literal: true

require_relative 'dates_calendar/error_codes'
require_relative 'com_error_codes'
require_relative 'dates_calc'
require_relative 'dates_calendar/error'
require_relative 'dates_calendar/company_calendar'

module HikariKit
  # 会社のカレンダー：文字で書いた定義（base=std;weekly=wed;dates=…）から営業日を数える・探す・動かす／営業時間で期限を求める／祝日の一覧。
  # 日付の計算モジュール（HikariKit::DatesCalc）に依存する。仕様は 説明書_日付の拡充モジュール.md。
  #
  #   K = HikariKit::DatesCalendar::Calendar
  #   K.add_business_days(Date.new(2026, 12, 25), 3, 'base=std')   # => 2026-12-30
  #   HikariKit::DatesCalendar::HolidayList.next_holiday(Date.new(2026, 12, 9))   # => ["2027-01-01", "元日"]
  module DatesCalendar
  end
end
