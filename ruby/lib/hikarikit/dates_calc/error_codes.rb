# frozen_string_literal: true

module HikariKit
  module DatesCalc
    # 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
    module ErrorCodes
      # 日付が YYYY-MM-DD の形ではありません
      DATE_FORMAT = 'HK-CALC-0001'

      # 年月が YYYY-MM の形ではありません
      YEAR_MONTH_FORMAT = 'HK-CALC-0002'

      # 月が 1〜12 の外です
      BAD_MONTH = 'HK-CALC-0003'

      # 年度の始まりの月が 1〜12 の外です
      BAD_FISCAL_START_MONTH = 'HK-CALC-0004'

      # 何番目か、曜日の指定が不正です
      BAD_NTH_OR_WEEKDAY = 'HK-CALC-0005'

      # その月に該当の曜日がありません
      NO_SUCH_WEEKDAY_IN_MONTH = 'HK-CALC-0006'

      # 終了日が開始日より前です
      END_BEFORE_START = 'HK-CALC-0007'

      # 期間の始めが終わりより後です
      PERIOD_REVERSED = 'HK-CALC-0008'

      # 一覧が 3,700 個を超えます
      LIST_TOO_LONG = 'HK-CALC-0009'

      # 曜日の組み合わせが 1〜127 の外です
      BAD_WEEKDAY_MASK = 'HK-CALC-0010'

      # 元号の名前か年が不正です
      BAD_ERA_NAME_OR_YEAR = 'HK-CALC-0011'

      # その元号にない年です
      NO_SUCH_ERA_YEAR = 'HK-CALC-0012'

      # 決まった桁数の半角数字ではありません
      CODE_DIGITS = 'HK-CALC-0013'

      # 元号の番号か年が不正です
      BAD_ERA_NUMBER_OR_YEAR = 'HK-CALC-0014'

      # エラーの文に足す引数の指定（内部用。ErrorCoded の部品に渡す）
      LOOK_CALC_WEEKDAY = 'date,style=|HK-COM-0001=1 HK-COM-0002=0'
      LOOK_CALC_WEEKDAY_NAME = 'date,style=|HK-COM-0001=1 HK-COM-0002=0'
      LOOK_CALC_IS_WEEKEND = 'date|HK-COM-0002=0'
      LOOK_CALC_NEXT_WEEKDAY = 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0'
      LOOK_CALC_PREV_WEEKDAY = 'date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0'
      LOOK_CALC_NTH_WEEKDAY = 'year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0'
      LOOK_CALC_ADD_DAYS = 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1'
      LOOK_CALC_ADD_WEEKS = 'date,n=|HK-COM-0002=0 HK-DATE-0002=0.1'
      LOOK_CALC_ADD_MONTHS = 'date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1'
      LOOK_CALC_ADD_YEARS = 'date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1'
      LOOK_CALC_ADD_YMD = 'date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3'
      LOOK_CALC_DIFF_DAYS = 'from,to|HK-COM-0002=0.1'
      LOOK_CALC_DIFF_WEEKS = 'from,to|HK-COM-0002=0.1'
      LOOK_CALC_DIFF_MONTHS = 'from,to|HK-COM-0002=0.1'
      LOOK_CALC_DIFF_YEARS = 'from,to|HK-COM-0002=0.1'
      LOOK_CALC_DIFF_YMD = 'from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1'
      LOOK_CALC_FIRST_OF_MONTH = 'date|HK-COM-0002=0'
      LOOK_CALC_END_OF_MONTH = 'date|HK-COM-0002=0'
      LOOK_CALC_DAYS_IN_MONTH = 'year=,month=|HK-CALC-0003=1 HK-DATE-0011=0'
      LOOK_CALC_IS_LEAP_YEAR = 'year=|HK-DATE-0011=0'
      LOOK_CALC_DAY_OF_YEAR = 'date|HK-COM-0002=0'
      LOOK_CALC_ADD_YEAR_MONTH = 'ym,n=|HK-CALC-0002=0 HK-DATE-0002=1'
      LOOK_CALC_DIFF_YEAR_MONTH = 'from_ym,to_ym|HK-CALC-0002=0.1'
      LOOK_CALC_LIST_YEAR_MONTHS = 'from_ym,to_ym|HK-CALC-0002=0.1'
      LOOK_CALC_WEEK_START = 'date,start=|HK-COM-0001=1 HK-COM-0002=0'
      LOOK_CALC_WEEK_END = 'date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0'
      LOOK_CALC_ISO_WEEK = 'date|HK-COM-0002=0'
      LOOK_CALC_ISO_WEEK_YEAR = 'date|HK-COM-0002=0'
      LOOK_CALC_WEEK_OF_MONTH = 'date,start=|HK-COM-0001=1 HK-COM-0002=0'
      LOOK_CALC_FISCAL_YEAR = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0'
      LOOK_CALC_FISCAL_YEAR_START = 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0'
      LOOK_CALC_FISCAL_YEAR_END = 'fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0'
      LOOK_CALC_FISCAL_QUARTER = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0'
      LOOK_CALC_QUARTER_START = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0'
      LOOK_CALC_QUARTER_END = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0'
      LOOK_CALC_FISCAL_HALF = 'date,start_month=|HK-CALC-0004=1 HK-COM-0002=0'
      LOOK_CALC_OVERLAPS = 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3'
      LOOK_CALC_OVERLAP_DAYS = 'a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3'
      LOOK_CALC_LIST_DAYS = 'from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1'
      LOOK_WAREKI_ERA_OF = 'date|HK-COM-0002=0 HK-DATE-0003=0'
      LOOK_WAREKI_ERA_YEAR = 'date|HK-COM-0002=0 HK-DATE-0003=0'
      LOOK_WAREKI_TO_SEIREKI = 'era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1'
      LOOK_WAREKI_YEAR_FROM_CODE = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1'
      LOOK_WAREKI_FROM_CODE = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1'
      LOOK_WAREKI_TO_CODE = 'date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0'
      LOOK_WAREKI_CODE_TO_YMD = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1'
      LOOK_WAREKI_YMD_TO_CODE = 'text,rule=|HK-CALC-0013=0 HK-COM-0001=1'
      LOOK_WAREKI_FORMAT_WITH_RULE = 'date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0'
      LOOK_CALC_ETO_OF_YEAR = 'year=|HK-DATE-0011=0'
      LOOK_CALC_ETO_OF_DAY = 'date|HK-COM-0002=0'
      LOOK_AGES_SCHOOL_GRADE = 'birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1'
      private_constant(
        :LOOK_CALC_WEEKDAY,
        :LOOK_CALC_WEEKDAY_NAME,
        :LOOK_CALC_IS_WEEKEND,
        :LOOK_CALC_NEXT_WEEKDAY,
        :LOOK_CALC_PREV_WEEKDAY,
        :LOOK_CALC_NTH_WEEKDAY,
        :LOOK_CALC_ADD_DAYS,
        :LOOK_CALC_ADD_WEEKS,
        :LOOK_CALC_ADD_MONTHS,
        :LOOK_CALC_ADD_YEARS,
        :LOOK_CALC_ADD_YMD,
        :LOOK_CALC_DIFF_DAYS,
        :LOOK_CALC_DIFF_WEEKS,
        :LOOK_CALC_DIFF_MONTHS,
        :LOOK_CALC_DIFF_YEARS,
        :LOOK_CALC_DIFF_YMD,
        :LOOK_CALC_FIRST_OF_MONTH,
        :LOOK_CALC_END_OF_MONTH,
        :LOOK_CALC_DAYS_IN_MONTH,
        :LOOK_CALC_IS_LEAP_YEAR,
        :LOOK_CALC_DAY_OF_YEAR,
        :LOOK_CALC_ADD_YEAR_MONTH,
        :LOOK_CALC_DIFF_YEAR_MONTH,
        :LOOK_CALC_LIST_YEAR_MONTHS,
        :LOOK_CALC_WEEK_START,
        :LOOK_CALC_WEEK_END,
        :LOOK_CALC_ISO_WEEK,
        :LOOK_CALC_ISO_WEEK_YEAR,
        :LOOK_CALC_WEEK_OF_MONTH,
        :LOOK_CALC_FISCAL_YEAR,
        :LOOK_CALC_FISCAL_YEAR_START,
        :LOOK_CALC_FISCAL_YEAR_END,
        :LOOK_CALC_FISCAL_QUARTER,
        :LOOK_CALC_QUARTER_START,
        :LOOK_CALC_QUARTER_END,
        :LOOK_CALC_FISCAL_HALF,
        :LOOK_CALC_OVERLAPS,
        :LOOK_CALC_OVERLAP_DAYS,
        :LOOK_CALC_LIST_DAYS,
        :LOOK_WAREKI_ERA_OF,
        :LOOK_WAREKI_ERA_YEAR,
        :LOOK_WAREKI_TO_SEIREKI,
        :LOOK_WAREKI_YEAR_FROM_CODE,
        :LOOK_WAREKI_FROM_CODE,
        :LOOK_WAREKI_TO_CODE,
        :LOOK_WAREKI_CODE_TO_YMD,
        :LOOK_WAREKI_YMD_TO_CODE,
        :LOOK_WAREKI_FORMAT_WITH_RULE,
        :LOOK_CALC_ETO_OF_YEAR,
        :LOOK_CALC_ETO_OF_DAY,
        :LOOK_AGES_SCHOOL_GRADE
      )
    end
  end
end
