//! 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// flags が 0〜255 の外です
pub const BAD_FLAGS: &str = "HK-NAYOSE-0001";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_NAYOSE_NORMALIZE_TEXT: &str = "input,flags=|HK-NAYOSE-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_NAYOSE_NORMALIZE_COMPANY: &str = "input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_NAYOSE_NORMALIZE_PERSON: &str = "input,flags=|HK-NAYOSE-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_NAYOSE_NORMALIZE_KANA: &str = "input,flags=|HK-NAYOSE-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_NAYOSE_NORMALIZE_ADDRESS: &str = "input,flags=|HK-NAYOSE-0001=1";
