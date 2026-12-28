# frozen_string_literal: true

require_relative 'dates_text/error_codes'
require_relative 'com_error_codes'
require_relative 'dates_calc'
require_relative 'dates_text/date_text'

module HikariKit
  # 日付の読み書きモジュール：いろいろな書き方の日付・年月を読む／Excel の表示形式の記号で書く／期間・年月を文字にする。
  # 日付の計算モジュール（HikariKit::DatesCalc）に依存する。仕様は docs/dates-ext.md。
  #
  #   T = HikariKit::DatesText::DateText
  #   T.parse_date('令和8年1月5日（月）')              # => 2026-01-05
  #   T.format_date(Date.new(2026, 12, 10), 'ggge年m月d日(aaa)')   # => "令和8年12月10日(木)"
  module DatesText
  end
end
