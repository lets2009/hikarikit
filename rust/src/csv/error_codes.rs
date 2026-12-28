//! CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 引用符が閉じていません
pub const UNCLOSED_QUOTE: &str = "HK-CSV-0001";

/// 閉じ引用符のあとに余計な文字があります
pub const TEXT_AFTER_QUOTE: &str = "HK-CSV-0002";

/// 行が多すぎます
pub const TOO_MANY_RECORDS: &str = "HK-CSV-0003";

/// 1 件ではありません
pub const NOT_ONE_RECORD: &str = "HK-CSV-0004";

/// 1 行ではありません
pub const NOT_ONE_ROW: &str = "HK-CSV-0005";

/// flags が 0〜3 の外です
pub const BAD_FLAGS: &str = "HK-CSV-0006";

/// 項目の数が負です
pub const NEGATIVE_COLUMN_COUNT: &str = "HK-CSV-0007";

/// 行・列が 1 より小さいです
pub const ROW_COL_TOO_SMALL: &str = "HK-CSV-0008";

/// 列が XFD（16384 列目）を超えています
pub const COLUMN_BEYOND_XFD: &str = "HK-CSV-0009";

/// 列名の書き方が不正です
pub const BAD_COLUMN_NAME: &str = "HK-CSV-0010";

/// 列番号が 1 より小さいです
pub const COLUMN_NUMBER_TOO_SMALL: &str = "HK-CSV-0011";

/// 行番号が不正です
pub const BAD_ROW_NUMBER: &str = "HK-CSV-0012";

/// 行が 1048576 を超えています
pub const ROW_BEYOND_LIMIT: &str = "HK-CSV-0013";

/// 範囲の書き方が不正です
pub const BAD_RANGE: &str = "HK-CSV-0014";
