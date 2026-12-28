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
