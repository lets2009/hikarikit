# frozen_string_literal: true

module HikariKit
  module DatesText
    # 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 日付・年月の書き方が読み取れません
      UNREADABLE = 'HK-DTEXT-0001'

      # 日付と曜日が合いません
      WEEKDAY_MISMATCH = 'HK-DTEXT-0002'

      # 表示形式の引用符が閉じていません
      UNCLOSED_QUOTE = 'HK-DTEXT-0003'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_TEXT_PARSE_DATE = 'text|HK-COM-0002=0 HK-DTEXT-0001=0'
      LOOK_TEXT_FORMAT_DATE = 'date,pattern|HK-COM-0002=0 HK-DATE-0003=0'
      LOOK_TEXT_FORMAT_RANGE = 'from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1'
      LOOK_TEXT_PARSE_YEAR_MONTH = 'text|HK-DTEXT-0001=0'
      LOOK_TEXT_FORMAT_YEAR_MONTH = 'ym,style=|HK-CALC-0002=0 HK-COM-0001=1'
      private_constant(
        :LOOK_TEXT_PARSE_DATE,
        :LOOK_TEXT_FORMAT_DATE,
        :LOOK_TEXT_FORMAT_RANGE,
        :LOOK_TEXT_PARSE_YEAR_MONTH,
        :LOOK_TEXT_FORMAT_YEAR_MONTH
      )
    end
  end
end
