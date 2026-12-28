# frozen_string_literal: true

require_relative 'text_check/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'encoding'
require_relative 'text_check/kind'
require_relative 'text_check/clean'

module HikariKit
  # 文字の検査・文字の整え（拡充）。既存の HikariKit::Text とは別のモジュール。
  # 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。言語の文字クラス・地域設定・浮動小数点は使わない。
  # 依存: CharEncoding（CP932 の表。検査の 3 関数だけ）。
  module TextCheck
  end
end
