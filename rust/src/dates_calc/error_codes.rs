//! 日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付が YYYY-MM-DD の形ではありません
pub const DATE_FORMAT: &str = "HK-CALC-0001";

/// 年月が YYYY-MM の形ではありません
pub const YEAR_MONTH_FORMAT: &str = "HK-CALC-0002";

/// 月が 1〜12 の外です
pub const BAD_MONTH: &str = "HK-CALC-0003";

/// 年度の始まりの月が 1〜12 の外です
pub const BAD_FISCAL_START_MONTH: &str = "HK-CALC-0004";

/// 何番目か、曜日の指定が不正です
pub const BAD_NTH_OR_WEEKDAY: &str = "HK-CALC-0005";

/// その月に該当の曜日がありません
pub const NO_SUCH_WEEKDAY_IN_MONTH: &str = "HK-CALC-0006";

/// 終了日が開始日より前です
pub const END_BEFORE_START: &str = "HK-CALC-0007";

/// 期間の始めが終わりより後です
pub const PERIOD_REVERSED: &str = "HK-CALC-0008";

/// 一覧が 3,700 個を超えます
pub const LIST_TOO_LONG: &str = "HK-CALC-0009";

/// 曜日の組み合わせが 1〜127 の外です
pub const BAD_WEEKDAY_MASK: &str = "HK-CALC-0010";

/// 元号の名前か年が不正です
pub const BAD_ERA_NAME_OR_YEAR: &str = "HK-CALC-0011";

/// その元号にない年です
pub const NO_SUCH_ERA_YEAR: &str = "HK-CALC-0012";

/// 決まった桁数の半角数字ではありません
pub const CODE_DIGITS: &str = "HK-CALC-0013";

/// 元号の番号か年が不正です
pub const BAD_ERA_NUMBER_OR_YEAR: &str = "HK-CALC-0014";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_CALC_WEEKDAY: &str = "date,style=|HK-COM-0001=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_WEEKDAY_NAME: &str = "date,style=|HK-COM-0001=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_IS_WEEKEND: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_NEXT_WEEKDAY: &str = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_PREV_WEEKDAY: &str = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_NTH_WEEKDAY: &str = "year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_DAYS: &str = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_WEEKS: &str = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_MONTHS: &str = "date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_YEARS: &str = "date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_YMD: &str = "date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_DAYS: &str = "from,to|HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_WEEKS: &str = "from,to|HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_MONTHS: &str = "from,to|HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_YEARS: &str = "from,to|HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_YMD: &str = "from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FIRST_OF_MONTH: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_END_OF_MONTH: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DAYS_IN_MONTH: &str = "year=,month=|HK-CALC-0003=1 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_IS_LEAP_YEAR: &str = "year=|HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DAY_OF_YEAR: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ADD_YEAR_MONTH: &str = "ym,n=|HK-CALC-0002=0 HK-DATE-0002=1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_DIFF_YEAR_MONTH: &str = "from_ym,to_ym|HK-CALC-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_LIST_YEAR_MONTHS: &str = "from_ym,to_ym|HK-CALC-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_WEEK_START: &str = "date,start=|HK-COM-0001=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_WEEK_END: &str = "date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ISO_WEEK: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ISO_WEEK_YEAR: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_WEEK_OF_MONTH: &str = "date,start=|HK-COM-0001=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FISCAL_YEAR: &str = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FISCAL_YEAR_START: &str = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FISCAL_YEAR_END: &str = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FISCAL_QUARTER: &str = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_QUARTER_START: &str = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_QUARTER_END: &str = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_FISCAL_HALF: &str = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_OVERLAPS: &str = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_OVERLAP_DAYS: &str = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_LIST_DAYS: &str = "from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_ERA_OF: &str = "date|HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_ERA_YEAR: &str = "date|HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_TO_SEIREKI: &str = "era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_YEAR_FROM_CODE: &str = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_FROM_CODE: &str = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_TO_CODE: &str = "date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_CODE_TO_YMD: &str = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_YMD_TO_CODE: &str = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_WAREKI_FORMAT_WITH_RULE: &str = "date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ETO_OF_YEAR: &str = "year=|HK-DATE-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CALC_ETO_OF_DAY: &str = "date|HK-COM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_AGES_SCHOOL_GRADE: &str = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1";
