//! 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// CP932 に無い文字があります
pub const CHAR_NOT_IN_CP932: &str = "HK-FIXED-0001";

/// 幅が小さすぎます
pub const BAD_WIDTH: &str = "HK-FIXED-0002";

/// 幅が大きすぎます
pub const WIDTH_TOO_LARGE: &str = "HK-FIXED-0003";

/// 埋め文字が 1 文字ではありません
pub const BAD_FILL_LENGTH: &str = "HK-FIXED-0004";

/// 埋め文字が CP932 に無い文字です
pub const FILL_NOT_IN_CP932: &str = "HK-FIXED-0005";

/// 値が幅・項目の長さを超えています
pub const VALUE_TOO_LONG: &str = "HK-FIXED-0006";

/// 数の桁があふれます
pub const DIGITS_OVERFLOW: &str = "HK-FIXED-0007";

/// 負の数は書けません
pub const NEGATIVE_NOT_ALLOWED: &str = "HK-FIXED-0008";

/// 項目の定義が空です
pub const SPEC_EMPTY: &str = "HK-FIXED-0009";

/// 項目が多すぎます
pub const TOO_MANY_FIELDS: &str = "HK-FIXED-0010";

/// 項目の定義が不正です
pub const BAD_FIELD_DEFINITION: &str = "HK-FIXED-0011";

/// レコードが長すぎます
pub const RECORD_TOO_LONG: &str = "HK-FIXED-0012";

/// CP932 として読めません
pub const BAD_CP932_BYTES: &str = "HK-FIXED-0013";

/// 項目の中身が種類と合いません
pub const FIELD_KIND_MISMATCH: &str = "HK-FIXED-0014";

/// 数字の項目が数字ではありません
pub const NOT_A_NUMBER: &str = "HK-FIXED-0015";

/// レコードの長さが定義と違います
pub const RECORD_LENGTH_MISMATCH: &str = "HK-FIXED-0016";

/// 値が項目の種類に合いません
pub const VALUE_KIND_MISMATCH: &str = "HK-FIXED-0017";

/// 数字の項目の値が数字ではありません
pub const VALUE_NOT_A_NUMBER: &str = "HK-FIXED-0018";

/// 項目の名前が定義と合いません
pub const FIELD_NAME_MISMATCH: &str = "HK-FIXED-0019";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_WIDTH_BYTE_LENGTH: &str = "input,other=|HK-COM-0001=1 HK-FIXED-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_WIDTH_FITS: &str = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_WIDTH_TRUNCATE: &str = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_PAD_LJUST: &str = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2";
#[allow(dead_code)]
pub(crate) const LOOK_PAD_RJUST: &str = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2";
#[allow(dead_code)]
pub(crate) const LOOK_PAD_ZERO_PAD: &str = "n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0";
#[allow(dead_code)]
pub(crate) const LOOK_RECORD_RECORD_LENGTH: &str = "spec|HK-FIXED-0009=0 HK-FIXED-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_RECORD_SPLIT: &str = "line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0";
#[allow(dead_code)]
pub(crate) const LOOK_RECORD_SPLIT_HEX: &str = "data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0";
#[allow(dead_code)]
pub(crate) const LOOK_RECORD_JOIN_HEX: &str = "spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1";
#[allow(dead_code)]
pub(crate) const LOOK_RECORD_JOIN: &str = "spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1";
