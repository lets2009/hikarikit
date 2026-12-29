//! 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 比べる列がキーの列と重なっています
pub const COLS_OVERLAP_KEY: &str = "HK-DELTA-0001";

/// 同じキーの行があります
pub const DUPLICATE_KEY: &str = "HK-DELTA-0002";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_DIFF: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_ADDED: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_DELETED: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_CHANGED_ROWS: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_SUMMARY: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_CHANGED_COLUMNS: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
#[allow(dead_code)]
pub(crate) const LOOK_DIFF_IS_SAME: &str = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
