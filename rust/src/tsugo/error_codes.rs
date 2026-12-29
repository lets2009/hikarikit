//! 突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// spec の書き方が不正です
pub const SPEC_SYNTAX: &str = "HK-TSUGO-0001";

/// spec の名前が不正です
pub const BAD_SPEC_NAME: &str = "HK-TSUGO-0002";

/// spec に key がありません
pub const MISSING_KEY: &str = "HK-TSUGO-0003";

/// key の列の組が不正です
pub const BAD_KEY: &str = "HK-TSUGO-0004";

/// cmp の指定が不正です
pub const BAD_CMP: &str = "HK-TSUGO-0005";

/// norm が 0〜255 の外です
pub const BAD_NORM: &str = "HK-TSUGO-0006";

/// match が不正です
pub const BAD_MATCH_MODE: &str = "HK-TSUGO-0007";

/// 列の番号が表の幅を超えています
pub const COLUMN_BEYOND_WIDTH: &str = "HK-TSUGO-0008";

/// 状態が不正です
pub const BAD_STATUS: &str = "HK-TSUGO-0009";

/// 組み合わせ探索の spec が不正です
pub const BAD_FIND_SPEC: &str = "HK-TSUGO-0010";

/// max が 100 を超えています
pub const MAX_TOO_LARGE: &str = "HK-TSUGO-0011";

/// 金額が範囲の外です
pub const AMOUNT_OUT_OF_RANGE: &str = "HK-TSUGO-0012";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_MATCH_RECONCILE: &str = "left,right,spec|HK-TSUGO-0001=2 HK-TSUGO-0002=2 HK-TSUGO-0004=2 HK-TSUGO-0005=2 HK-TSUGO-0007=2 HK-TSUGO-0008=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_MATCH_SUMMARY: &str = "result|HK-TSUGO-0009=0";
#[allow(dead_code)]
pub(crate) const LOOK_COMBINATION_FIND: &str = "amounts,target,spec|HK-TSUGO-0001=2 HK-TSUGO-0010=2 HK-TSUGO-0012=0.1";
