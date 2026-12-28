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
