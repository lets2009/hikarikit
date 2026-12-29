//! 日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 祝日の表にない年です
pub const HOLIDAY_YEAR_OUT_OF_RANGE: &str = "HK-DATE-0001";

/// 日付が扱える範囲の外です
pub const DATE_OUT_OF_RANGE: &str = "HK-DATE-0002";

/// 和暦で扱えない年です
pub const WAREKI_OUT_OF_RANGE: &str = "HK-DATE-0003";

/// その元号の期間にない日です
pub const OUTSIDE_ERA: &str = "HK-DATE-0004";

/// 和暦の年が不正です
pub const BAD_ERA_YEAR: &str = "HK-DATE-0005";

/// 和暦として読めません
pub const WAREKI_UNREADABLE: &str = "HK-DATE-0006";

/// 基準日が生年月日より前です
pub const BASE_BEFORE_BIRTH: &str = "HK-DATE-0007";

/// 営業日が見つかりません
pub const NO_BUSINESS_DAY: &str = "HK-DATE-0008";

/// 締め日・支払日の指定が不正です
pub const BAD_PAYMENT_TERMS: &str = "HK-DATE-0009";

/// 何番目か、月の指定が不正です
pub const BAD_NTH_OR_MONTH: &str = "HK-DATE-0010";

/// 年が 1〜9999 の外です
pub const YEAR_OUT_OF_RANGE: &str = "HK-DATE-0011";

/// その月に、指定した番目の営業日はありません
pub const NOT_ENOUGH_BUSINESS_DAYS: &str = "HK-DATE-0012";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_FORMAT: &str = "date,style=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_PARSE: &str = "text|HK-DATE-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_HOLIDAYS_NAME_OF: &str = "date|HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_HOLIDAYS_IS_HOLIDAY: &str = "date|HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_IS_BUSINESS_DAY: &str = "date|HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_ADD_BUSINESS_DAYS: &str = "date,n=|HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_ADJUST: &str = "date,mode=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_COUNT_BUSINESS_DAYS: &str = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_PAYMENT_DATE: &str = "date,closing_day=,months_after=,pay_day=,mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0 HK-DATE-0009=1.2.3";
#[allow(dead_code)]
pub(crate) const LOOK_BUSINESS_CALENDAR_NTH_BUSINESS_DAY_OF_MONTH: &str = "year=,month=,n=|HK-DATE-0010=1.2 HK-DATE-0011=0 HK-DATE-0012=2";
#[allow(dead_code)]
pub(crate) const LOOK_AGES_AGE: &str = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_AGES_SCHOOL_ENTRY_YEAR: &str = "birth|HK-COM-0002=0";
