//! 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// flags の値が範囲の外です
pub const BAD_FLAGS: &str = "HK-TCHK-0001";

/// 1 文字ではありません
pub const NOT_ONE_CHAR: &str = "HK-TCHK-0002";

/// 水準が 1・2 以外です
pub const BAD_LEVEL: &str = "HK-TCHK-0003";

/// 郵便番号の形ではありません
pub const BAD_POSTAL_FORMAT: &str = "HK-TCHK-0004";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_ZENKAKU_KANA: &str = "input,flags=|HK-TCHK-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_HANKAKU_KANA: &str = "input,flags=|HK-TCHK-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_HIRAGANA: &str = "input,flags=|HK-TCHK-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_ALNUM: &str = "input,width=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_DIGITS: &str = "input,width=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_JIS_LEVEL: &str = "char|HK-TCHK-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_JIS_X0208: &str = "input,max_level=,single_byte=|HK-TCHK-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_FIND_CONTROL: &str = "input,flags=|HK-TCHK-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_POSTAL_CODE: &str = "input,style=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_FORMAT_POSTAL_CODE: &str = "input,hyphen=|HK-TCHK-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_KIND_IS_KANA_NAME: &str = "input,kind=,sep=|HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_CLEAN_TRIM: &str = "input,scope=,mode=|HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_CLEAN_SQUEEZE_SPACES: &str = "input,scope=,keep=|HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_CLEAN_NORMALIZE_NEWLINE: &str = "input,style=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_CLEAN_REMOVE_CONTROL: &str = "input,flags=|HK-TCHK-0001=1";
