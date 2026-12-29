// 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付の計算のエラー番号
public enum DatesCalcErrorCodes {
    /// 日付が YYYY-MM-DD の形ではありません
    public static let dateFormat = "HK-CALC-0001"

    /// 年月が YYYY-MM の形ではありません
    public static let yearMonthFormat = "HK-CALC-0002"

    /// 月が 1〜12 の外です
    public static let badMonth = "HK-CALC-0003"

    /// 年度の始まりの月が 1〜12 の外です
    public static let badFiscalStartMonth = "HK-CALC-0004"

    /// 何番目か、曜日の指定が不正です
    public static let badNthOrWeekday = "HK-CALC-0005"

    /// その月に該当の曜日がありません
    public static let noSuchWeekdayInMonth = "HK-CALC-0006"

    /// 終了日が開始日より前です
    public static let endBeforeStart = "HK-CALC-0007"

    /// 期間の始めが終わりより後です
    public static let periodReversed = "HK-CALC-0008"

    /// 一覧が 3,700 個を超えます
    public static let listTooLong = "HK-CALC-0009"

    /// 曜日の組み合わせが 1〜127 の外です
    public static let badWeekdayMask = "HK-CALC-0010"

    /// 元号の名前か年が不正です
    public static let badEraNameOrYear = "HK-CALC-0011"

    /// その元号にない年です
    public static let noSuchEraYear = "HK-CALC-0012"

    /// 決まった桁数の半角数字ではありません
    public static let codeDigits = "HK-CALC-0013"

    /// 元号の番号か年が不正です
    public static let badEraNumberOrYear = "HK-CALC-0014"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_CALC_WEEKDAY = "date,style=|HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_CALC_WEEKDAY_NAME = "date,style=|HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_CALC_IS_WEEKEND = "date|HK-COM-0002=0"
    static let LOOK_CALC_NEXT_WEEKDAY = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
    static let LOOK_CALC_PREV_WEEKDAY = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
    static let LOOK_CALC_NTH_WEEKDAY = "year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0"
    static let LOOK_CALC_ADD_DAYS = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1"
    static let LOOK_CALC_ADD_WEEKS = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1"
    static let LOOK_CALC_ADD_MONTHS = "date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1"
    static let LOOK_CALC_ADD_YEARS = "date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1"
    static let LOOK_CALC_ADD_YMD = "date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3"
    static let LOOK_CALC_DIFF_DAYS = "from,to|HK-COM-0002=0.1"
    static let LOOK_CALC_DIFF_WEEKS = "from,to|HK-COM-0002=0.1"
    static let LOOK_CALC_DIFF_MONTHS = "from,to|HK-COM-0002=0.1"
    static let LOOK_CALC_DIFF_YEARS = "from,to|HK-COM-0002=0.1"
    static let LOOK_CALC_DIFF_YMD = "from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1"
    static let LOOK_CALC_FIRST_OF_MONTH = "date|HK-COM-0002=0"
    static let LOOK_CALC_END_OF_MONTH = "date|HK-COM-0002=0"
    static let LOOK_CALC_DAYS_IN_MONTH = "year=,month=|HK-CALC-0003=1 HK-DATE-0011=0"
    static let LOOK_CALC_IS_LEAP_YEAR = "year=|HK-DATE-0011=0"
    static let LOOK_CALC_DAY_OF_YEAR = "date|HK-COM-0002=0"
    static let LOOK_CALC_ADD_YEAR_MONTH = "ym,n=|HK-CALC-0002=0 HK-DATE-0002=1"
    static let LOOK_CALC_DIFF_YEAR_MONTH = "from_ym,to_ym|HK-CALC-0002=0.1"
    static let LOOK_CALC_LIST_YEAR_MONTHS = "from_ym,to_ym|HK-CALC-0002=0.1"
    static let LOOK_CALC_WEEK_START = "date,start=|HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_CALC_WEEK_END = "date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0"
    static let LOOK_CALC_ISO_WEEK = "date|HK-COM-0002=0"
    static let LOOK_CALC_ISO_WEEK_YEAR = "date|HK-COM-0002=0"
    static let LOOK_CALC_WEEK_OF_MONTH = "date,start=|HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_CALC_FISCAL_YEAR = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
    static let LOOK_CALC_FISCAL_YEAR_START = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0"
    static let LOOK_CALC_FISCAL_YEAR_END = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0"
    static let LOOK_CALC_FISCAL_QUARTER = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
    static let LOOK_CALC_QUARTER_START = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
    static let LOOK_CALC_QUARTER_END = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0"
    static let LOOK_CALC_FISCAL_HALF = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0"
    static let LOOK_CALC_OVERLAPS = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3"
    static let LOOK_CALC_OVERLAP_DAYS = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3"
    static let LOOK_CALC_LIST_DAYS = "from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1"
    static let LOOK_WAREKI_ERA_OF = "date|HK-COM-0002=0 HK-DATE-0003=0"
    static let LOOK_WAREKI_ERA_YEAR = "date|HK-COM-0002=0 HK-DATE-0003=0"
    static let LOOK_WAREKI_TO_SEIREKI = "era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1"
    static let LOOK_WAREKI_YEAR_FROM_CODE = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
    static let LOOK_WAREKI_FROM_CODE = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
    static let LOOK_WAREKI_TO_CODE = "date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0"
    static let LOOK_WAREKI_CODE_TO_YMD = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
    static let LOOK_WAREKI_YMD_TO_CODE = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1"
    static let LOOK_WAREKI_FORMAT_WITH_RULE = "date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0"
    static let LOOK_CALC_ETO_OF_YEAR = "year=|HK-DATE-0011=0"
    static let LOOK_CALC_ETO_OF_DAY = "date|HK-COM-0002=0"
    static let LOOK_AGES_SCHOOL_GRADE = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1"
}
