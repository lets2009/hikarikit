# frozen_string_literal: true

module HikariKit
  module Bizcore
    # 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 答えが 64 ビットの整数に入りません
      INT64_OVERFLOW = 'HK-BIZ-0001'

      # 割る数が 0 以下です
      BAD_DIVISOR = 'HK-BIZ-0002'

      # 答えが扱える範囲の外です
      ANSWER_OUT_OF_RANGE = 'HK-BIZ-0003'

      # 負の数の平方根は求められません
      NEGATIVE_SQRT = 'HK-BIZ-0004'

      # 整数として読めません
      NOT_INTEGER = 'HK-BIZ-0005'

      # 整数が決められた範囲の外です
      INTEGER_NOT_ALLOWED = 'HK-BIZ-0006'

      # 整数が大きすぎます
      INTEGER_TOO_LARGE = 'HK-BIZ-0007'

      # 小数として読めません
      NOT_DECIMAL = 'HK-BIZ-0008'

      # 小数点以下の桁が多すぎます
      TOO_MANY_DECIMALS = 'HK-BIZ-0009'

      # 整数部の桁が多すぎます
      TOO_MANY_INT_DIGITS = 'HK-BIZ-0010'

      # 小数の桁が多すぎます
      DECIMAL_TOO_LONG = 'HK-BIZ-0011'

      # spec の小数の指定が不正です
      BAD_DECIMAL_SPEC = 'HK-BIZ-0012'

      # 値が大きすぎます
      VALUE_TOO_LARGE = 'HK-BIZ-0013'

      # 件数が多すぎます
      TOO_MANY_ITEMS = 'HK-BIZ-0014'

      # 表の行が多すぎます
      TOO_MANY_ROWS = 'HK-BIZ-0015'

      # 小数点以下の桁数の指定が 0〜9 の外です
      BAD_DIGITS = 'HK-BIZ-0016'

      # spec の書き方が不正です
      SPEC_SYNTAX = 'HK-BIZ-0017'

      # spec の名前が不正です
      SPEC_UNKNOWN_NAME = 'HK-BIZ-0018'

      # spec に必要な名前がありません
      SPEC_MISSING_NAME = 'HK-BIZ-0019'
    end
  end
end
