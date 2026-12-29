// 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付・暦のエラー番号
public enum DatesErrorCodes {
    /// 祝日の表にない年です
    public static let holidayYearOutOfRange = "HK-DATE-0001"

    /// 日付が扱える範囲の外です
    public static let dateOutOfRange = "HK-DATE-0002"

    /// 和暦で扱えない年です
    public static let warekiOutOfRange = "HK-DATE-0003"

    /// その元号の期間にない日です
    public static let outsideEra = "HK-DATE-0004"

    /// 和暦の年が不正です
    public static let badEraYear = "HK-DATE-0005"

    /// 和暦として読めません
    public static let warekiUnreadable = "HK-DATE-0006"

    /// 基準日が生年月日より前です
    public static let baseBeforeBirth = "HK-DATE-0007"

    /// 営業日が見つかりません
    public static let noBusinessDay = "HK-DATE-0008"

    /// 締め日・支払日の指定が不正です
    public static let badPaymentTerms = "HK-DATE-0009"

    /// 何番目か、月の指定が不正です
    public static let badNthOrMonth = "HK-DATE-0010"

    /// 年が 1〜9999 の外です
    public static let yearOutOfRange = "HK-DATE-0011"

    /// その月に、指定した番目の営業日はありません
    public static let notEnoughBusinessDays = "HK-DATE-0012"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_WAREKI_FORMAT = "date,style=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0"
    static let LOOK_WAREKI_PARSE = "text|HK-DATE-0006=0"
    static let LOOK_HOLIDAYS_NAME_OF = "date|HK-COM-0002=0 HK-DATE-0001=0"
    static let LOOK_HOLIDAYS_IS_HOLIDAY = "date|HK-COM-0002=0 HK-DATE-0001=0"
    static let LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY = "date|HK-COM-0002=0 HK-DATE-0001=0"
    static let LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS = "date,n=|HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0"
    static let LOOK_BUSINESS_CALENDAR_ADJUST = "date,mode=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0"
    static let LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1"
    static let LOOK_BUSINESS_CALENDAR_PAYMENT_DATE = "date,closing_day=,months_after=,pay_day=,mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-DATE-0009=1.2.3"
    static let LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH = "year=,month=,n=|HK-DATE-0010=1.2 HK-DATE-0011=0 HK-DATE-0012=2"
    static let LOOK_AGES_AGE = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1"
    static let LOOK_AGES_SCHOOL_ENTRY_YEAR = "birth|HK-COM-0002=0"
}
