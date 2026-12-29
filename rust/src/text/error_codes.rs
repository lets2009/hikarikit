//! 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 全銀フォーマットで使えない文字です
pub const CHAR_NOT_ZENGIN: &str = "HK-TEXT-0001";

/// 同じ種類の略語が 2 回あります
pub const DUPLICATE_ABBREVIATION: &str = "HK-TEXT-0002";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_ZENGIN_TO_ZENGIN: &str = "input,ext=|HK-TEXT-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_ZENGIN_TO_ZENGIN_BYTES: &str = "input,ext=|HK-TEXT-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_ZENGIN_ACCOUNT_NAME: &str = "input,ext=|HK-TEXT-0001=0 HK-TEXT-0002=0";
