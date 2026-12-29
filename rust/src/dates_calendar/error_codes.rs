//! 会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 定義の項目の名前が不正です
pub const UNKNOWN_OR_DUPLICATE_NAME: &str = "HK-CAL-0001";

/// 定義の項目に「=」がありません
pub const MISSING_EQUALS: &str = "HK-CAL-0002";

/// base か holiday の値が不正です
pub const BAD_BASE_OR_HOLIDAY: &str = "HK-CAL-0003";

/// 毎週・第何曜日の指定が不正です
pub const BAD_WEEKLY_OR_NTH: &str = "HK-CAL-0004";

/// 毎年の休みの日付が不正です
pub const BAD_YEARLY_ITEM: &str = "HK-CAL-0005";

/// dates・work の日付の指定が不正です
pub const BAD_DATE_ITEM: &str = "HK-CAL-0006";

/// 営業時間の指定が不正です
pub const BAD_HOURS: &str = "HK-CAL-0007";

/// 日時が YYYY-MM-DD HH:MM の形ではありません
pub const BAD_DATETIME: &str = "HK-CAL-0008";

/// 分に負の数は渡せません
pub const NEGATIVE_MINUTES: &str = "HK-CAL-0009";

/// 3,700 日探しても営業日がありません
pub const NO_BUSINESS_DAY_IN_LIMIT: &str = "HK-CAL-0010";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_NORMALIZE: &str = "calendar|HK-CAL-0001=0 HK-CAL-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_IS_BUSINESS_DAY: &str = "date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_CLOSED_REASON: &str = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_NEXT_BUSINESS_DAY: &str = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_PREV_BUSINESS_DAY: &str = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_ADD_BUSINESS_DAYS: &str = "date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_ADJUST: &str = "date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_COUNT_BUSINESS_DAYS: &str = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_LIST_BUSINESS_DAYS: &str = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_LIST_CLOSED_DAYS: &str = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_BUSINESS_DAYS_IN_MONTH: &str = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_NTH_BUSINESS_DAY: &str = "year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_LAST_BUSINESS_DAY: &str = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_ADD_BUSINESS_MINUTES: &str = "datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_CALENDAR_BUSINESS_MINUTES_BETWEEN: &str = "from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_HOLIDAYS_LIST_YEAR: &str = "year=|HK-DATE-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_HOLIDAYS_LIST_RANGE: &str = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_HOLIDAYS_NEXT_HOLIDAY: &str = "date|HK-COM-0002=0 HK-DATE-0001=0";
