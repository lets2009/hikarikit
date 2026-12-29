# frozen_string_literal: true

module HikariKit
  module Numtext
    # 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 文字列が長すぎます
      TEXT_TOO_LONG = 'HK-NTEXT-0001'

      # 「¥」と「円」が両方あります
      CURRENCY_MARK_CONFLICT = 'HK-NTEXT-0002'

      # 符号が 2 つ以上あります
      TOO_MANY_SIGNS = 'HK-NTEXT-0003'

      # 数字として読めません
      NOT_A_NUMBER = 'HK-NTEXT-0004'

      # 単位の順序が不正です
      BAD_UNIT_ORDER = 'HK-NTEXT-0005'

      # 桁数が多すぎます
      TOO_MANY_DIGITS = 'HK-NTEXT-0006'

      # 値が扱える範囲の外です
      VALUE_OUT_OF_RANGE = 'HK-NTEXT-0007'

      # 小数点以下の桁数が 0〜18 の外です
      SCALE_OUT_OF_RANGE = 'HK-NTEXT-0008'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_PARSE_AMOUNT = 'text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0'
      LOOK_PARSE_FIXED = 'text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0'
      LOOK_KANJI_PARSE = 'text|HK-NTEXT-0001=0 HK-NTEXT-0004=0'
      LOOK_KANJI_TO_POSITIONAL = 'number|HK-COM-0005=0 HK-NTEXT-0007=0'
      LOOK_FORMAT_FIXED = 'value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1'
      LOOK_FORMAT_NEGATIVE = 'amount,style=|HK-COM-0001=1 HK-COM-0005=0'
      LOOK_FORMAT_MAN_OKU = 'amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0'
      LOOK_FORMAT_TO_UNIT = 'amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0'
      LOOK_FORMAT_FROM_UNIT = 'value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0'
      LOOK_FIXED_RESCALE = 'value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2'
      private_constant(
        :LOOK_PARSE_AMOUNT,
        :LOOK_PARSE_FIXED,
        :LOOK_KANJI_PARSE,
        :LOOK_KANJI_TO_POSITIONAL,
        :LOOK_FORMAT_FIXED,
        :LOOK_FORMAT_NEGATIVE,
        :LOOK_FORMAT_MAN_OKU,
        :LOOK_FORMAT_TO_UNIT,
        :LOOK_FORMAT_FROM_UNIT,
        :LOOK_FIXED_RESCALE
      )
    end
  end
end
