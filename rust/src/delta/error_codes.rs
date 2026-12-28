//! 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 比べる列がキーの列と重なっています
pub const COLS_OVERLAP_KEY: &str = "HK-DELTA-0001";

/// 同じキーの行があります
pub const DUPLICATE_KEY: &str = "HK-DELTA-0002";
