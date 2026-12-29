//! 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字列が長すぎます
pub const TEXT_TOO_LONG: &str = "HK-NTEXT-0001";

/// 「¥」と「円」が両方あります
pub const CURRENCY_MARK_CONFLICT: &str = "HK-NTEXT-0002";

/// 符号が 2 つ以上あります
pub const TOO_MANY_SIGNS: &str = "HK-NTEXT-0003";

/// 数字として読めません
pub const NOT_A_NUMBER: &str = "HK-NTEXT-0004";

/// 単位の順序が不正です
pub const BAD_UNIT_ORDER: &str = "HK-NTEXT-0005";

/// 桁数が多すぎます
pub const TOO_MANY_DIGITS: &str = "HK-NTEXT-0006";

/// 値が扱える範囲の外です
pub const VALUE_OUT_OF_RANGE: &str = "HK-NTEXT-0007";

/// 小数点以下の桁数が 0〜18 の外です
pub const SCALE_OUT_OF_RANGE: &str = "HK-NTEXT-0008";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_PARSE_AMOUNT: &str = "text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_PARSE_FIXED: &str = "text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_PARSE: &str = "text|HK-NTEXT-0001=0 HK-NTEXT-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_KANJI_TO_POSITIONAL: &str = "number|HK-COM-0005=0 HK-NTEXT-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_FIXED: &str = "value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_NEGATIVE: &str = "amount,style=|HK-COM-0001=1 HK-COM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_MAN_OKU: &str = "amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_TO_UNIT: &str = "amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_FROM_UNIT: &str = "value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_FIXED_RESCALE: &str = "value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2";
