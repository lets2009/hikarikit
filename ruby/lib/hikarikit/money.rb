# frozen_string_literal: true

require_relative 'money/error_codes'
require_relative 'com_error_codes'
require_relative 'money/error'
require_relative 'money/rounding'
require_relative 'money/tax'
require_relative 'money/kanji_numbers'

module HikariKit
  # 金額モジュール（端数処理・消費税・インボイス・漢数字と大字）。すべて整数（円）で計算し、浮動小数点は使わない。
  module Money
  end
end
