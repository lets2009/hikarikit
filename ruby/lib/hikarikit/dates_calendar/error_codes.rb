# frozen_string_literal: true

module HikariKit
  module DatesCalendar
    # 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 定義の項目の名前が不正です
      UNKNOWN_OR_DUPLICATE_NAME = 'HK-CAL-0001'

      # 定義の項目に「=」がありません
      MISSING_EQUALS = 'HK-CAL-0002'

      # base か holiday の値が不正です
      BAD_BASE_OR_HOLIDAY = 'HK-CAL-0003'

      # 毎週・第何曜日の指定が不正です
      BAD_WEEKLY_OR_NTH = 'HK-CAL-0004'

      # 毎年の休みの日付が不正です
      BAD_YEARLY_ITEM = 'HK-CAL-0005'

      # dates・work の日付の指定が不正です
      BAD_DATE_ITEM = 'HK-CAL-0006'

      # 営業時間の指定が不正です
      BAD_HOURS = 'HK-CAL-0007'

      # 日時が YYYY-MM-DD HH:MM の形ではありません
      BAD_DATETIME = 'HK-CAL-0008'

      # 分に負の数は渡せません
      NEGATIVE_MINUTES = 'HK-CAL-0009'

      # 3,700 日探しても営業日がありません
      NO_BUSINESS_DAY_IN_LIMIT = 'HK-CAL-0010'
    end
  end
end
