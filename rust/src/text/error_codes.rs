//! 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 全銀フォーマットで使えない文字です
pub const CHAR_NOT_ZENGIN: &str = "HK-TEXT-0001";

/// 同じ種類の略語が 2 回あります
pub const DUPLICATE_ABBREVIATION: &str = "HK-TEXT-0002";
