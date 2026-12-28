//! 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 金額が扱える範囲の外です
pub const AMOUNT_OUT_OF_RANGE: &str = "HK-MONEY-0001";

/// 税率が 0〜100 の外です
pub const RATE_OUT_OF_RANGE: &str = "HK-MONEY-0002";

/// 割る数が 0 以下です
pub const DENOMINATOR_NOT_POSITIVE: &str = "HK-MONEY-0003";

/// 漢数字・大字にできる範囲の外です
pub const KANJI_OUT_OF_RANGE: &str = "HK-MONEY-0004";

/// 領収書の金額が扱える範囲の外です
pub const RECEIPT_AMOUNT_OUT_OF_RANGE: &str = "HK-MONEY-0005";

/// 表の欄が整数ではありません
pub const CELL_NOT_INTEGER: &str = "HK-MONEY-0006";
