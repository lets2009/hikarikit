//! 日付の読み書きのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 日付・年月の書き方が読み取れません
pub const UNREADABLE: &str = "HK-DTEXT-0001";

/// 日付と曜日が合いません
pub const WEEKDAY_MISMATCH: &str = "HK-DTEXT-0002";

/// 表示形式の引用符が閉じていません
pub const UNCLOSED_QUOTE: &str = "HK-DTEXT-0003";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_TEXT_PARSE_DATE: &str = "text|HK-COM-0002=0 HK-DTEXT-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TEXT_FORMAT_DATE: &str = "date,pattern|HK-COM-0002=0 HK-DATE-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_TEXT_FORMAT_RANGE: &str = "from,to,style=|HK-CALC-0007=0.1 HK-COM-0001=2 HK-COM-0002=0.1 HK-DATE-0003=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_TEXT_PARSE_YEAR_MONTH: &str = "text|HK-DTEXT-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_TEXT_FORMAT_YEAR_MONTH: &str = "ym,style=|HK-CALC-0002=0 HK-COM-0001=1";
