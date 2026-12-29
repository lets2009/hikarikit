//! 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 桁数が 1〜18 の外です
pub const BAD_DIGIT_COUNT: &str = "HK-DEC-0001";

/// 値が桁数に入りません
pub const DIGITS_OVERFLOW: &str = "HK-DEC-0002";

/// データが空です
pub const EMPTY_DATA: &str = "HK-DEC-0003";

/// 桁の部分が読めません
pub const BAD_DIGIT_BYTE: &str = "HK-DEC-0004";

/// 符号が読めません
pub const BAD_SIGN: &str = "HK-DEC-0005";

/// バイト数が多すぎます
pub const TOO_MANY_BYTES: &str = "HK-DEC-0006";

/// 18 桁を超えます
pub const VALUE_TOO_MANY_DIGITS: &str = "HK-DEC-0007";

/// バイト数が桁数と合いません
pub const BYTE_LENGTH_MISMATCH: &str = "HK-DEC-0008";

/// 値が PICTURE の桁数に収まりません
pub const PICTURE_OVERFLOW: &str = "HK-DEC-0009";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_PACKED_ENCODE: &str = "value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_PACKED_DECODE: &str = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_PACKED_IS_VALID: &str = "data,style=,signed=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_ZONED_ENCODE: &str = "value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_ZONED_DECODE: &str = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_ZONED_IS_VALID: &str = "data,style=,signed=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_BINARY_SIZE: &str = "digits=,table=|HK-COM-0001=1 HK-DEC-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_BINARY_ENCODE: &str = "value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_BINARY_DECODE: &str = "data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0";
