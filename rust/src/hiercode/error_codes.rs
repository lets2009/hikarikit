//! 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 段の桁数の指定が不正です
pub const BAD_WIDTHS: &str = "HK-HCODE-0001";

/// 区切り文字の指定が不正です
pub const BAD_SEP: &str = "HK-HCODE-0002";

/// 使う文字の指定が不正です
pub const BAD_CHARS: &str = "HK-HCODE-0003";

/// コードが空です
pub const CODE_EMPTY: &str = "HK-HCODE-0004";

/// コードの長さが不正です
pub const BAD_CODE_LENGTH: &str = "HK-HCODE-0005";

/// 段の数が不正です
pub const BAD_LEVEL_COUNT: &str = "HK-HCODE-0006";

/// 段の書き方が不正です
pub const BAD_SEGMENT: &str = "HK-HCODE-0007";

/// 段が 0 です
pub const ZERO_SEGMENT: &str = "HK-HCODE-0008";

/// 段の数が多すぎます
pub const TOO_MANY_LEVELS: &str = "HK-HCODE-0009";

/// 段の桁数に入りません
pub const SEGMENT_OVERFLOW: &str = "HK-HCODE-0010";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_CODE_VALIDATE: &str = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_LEVEL: &str = "code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_SEGMENTS: &str = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_JOIN: &str = "segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_PARENT: &str = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_ANCESTORS: &str = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_IS_ANCESTOR: &str = "a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_SORT: &str = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_TO_TABLE: &str = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_FROM_TABLE: &str = "table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CODE_NEXT_SIBLING: &str = "codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1";
