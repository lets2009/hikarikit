# frozen_string_literal: true

require_relative 'csv/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'csv/util'
require_relative 'csv/line'
require_relative 'csv/sheet'
require_relative 'csv/cell'

module HikariKit
  # CSV・TSV・Excel のセル番地（拡充）。Ruby 標準の csv ライブラリは使わない。
  # 表は「行 × 文字列の列」の配列。区切り delim: 0 ,・1 タブ・2 ;・3 |。
  module Csv
  end
end
