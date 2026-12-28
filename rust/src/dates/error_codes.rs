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
