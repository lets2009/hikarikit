# frozen_string_literal: true

require_relative 'decimal_format/error_codes'
require_relative 'com_error_codes'
require_relative 'bizcore'
require_relative 'decimal_format/util'
require_relative 'decimal_format/packed'
require_relative 'decimal_format/zoned'
require_relative 'decimal_format/binary'

module HikariKit
  # 10 進数の形式（decimal_format）: パック 10 進（COMP-3）・ゾーン 10 進・バイナリ（COMP）。
  # 設計書 docs/decimal_format-design.md・説明書 docs/decimal_format.md。
  #
  # COBOL・汎用機のデータとの変換。値は 64 ビットの整数で、小数点の位置（V）は持たない。バイト列はバイナリの String。
  # 依存: Bizcore だけ。
  module DecimalFormat
  end
end
