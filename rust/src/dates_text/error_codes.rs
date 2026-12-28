//! 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付・年月の書き方が読み取れません
pub const UNREADABLE: &str = "HK-DTEXT-0001";

/// 日付と曜日が合いません
pub const WEEKDAY_MISMATCH: &str = "HK-DTEXT-0002";

/// 表示形式の引用符が閉じていません
pub const UNCLOSED_QUOTE: &str = "HK-DTEXT-0003";
