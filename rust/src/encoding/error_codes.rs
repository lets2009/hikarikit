//! 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 置き換え表の書き方が不正です
pub const BAD_REPLACE_TABLE: &str = "HK-ENC-0001";

/// 表の項目が多すぎます
pub const TABLE_TOO_LARGE: &str = "HK-ENC-0002";

/// UTF-8 として読めないバイトがあります
pub const BAD_UTF8: &str = "HK-ENC-0003";

/// UTF-16 として読めないバイトがあります
pub const BAD_UTF16: &str = "HK-ENC-0004";

/// 先頭に BOM がありません
pub const NO_BOM: &str = "HK-ENC-0005";

/// 変換できない文字があります
pub const CHAR_NOT_CONVERTIBLE: &str = "HK-ENC-0006";

/// 読めないバイトがあります
pub const BAD_BYTES: &str = "HK-ENC-0007";

/// 変換表の書き方が不正です
pub const BAD_CONVERSION_TABLE: &str = "HK-ENC-0008";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_CONVERT_APPLY_REPLACE_TABLE: &str = "input,map|HK-ENC-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_UTF8_DECODE: &str = "data|HK-ENC-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_UTF16_ENCODE: &str = "input,endian=,bom=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_UTF16_DECODE: &str = "data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_CP932_ENCODE: &str = "input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_CP932_FIND_UNCONVERTIBLE: &str = "input,map|HK-ENC-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_CP932_DECODE: &str = "data,on_error=|HK-COM-0001=1 HK-ENC-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_EBCDIC_ENCODE: &str = "input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_EBCDIC_DECODE: &str = "data,ccsid=,on_error=|HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_EBCDIC_FIND_UNCONVERTIBLE: &str = "input,ccsid=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_EBCDIC_IS_VALID: &str = "data,ccsid=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_CUSTOM_CHECK_TABLE: &str = "table|HK-ENC-0008=0";
#[allow(dead_code)]
pub(crate) const LOOK_CUSTOM_ENCODE: &str = "input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1";
#[allow(dead_code)]
pub(crate) const LOOK_CUSTOM_DECODE: &str = "data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1";
