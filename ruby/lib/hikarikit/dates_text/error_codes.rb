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
    end
  end
end
