//! 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 列番号の指定が不正です
pub const BAD_COLUMN_LIST: &str = "HK-REPORT-0001";

/// 行の列数がそろっていません
pub const RAGGED_ROWS: &str = "HK-REPORT-0002";

/// 列がありません
pub const NO_COLUMNS: &str = "HK-REPORT-0003";

/// 列番号が列数を超えています
pub const COLUMN_OUT_OF_TABLE: &str = "HK-REPORT-0004";

/// キーが多すぎます
pub const TOO_MANY_KEYS: &str = "HK-REPORT-0005";

/// 見出しの列の指定が不正です
pub const BAD_LABEL_COLUMN: &str = "HK-REPORT-0006";

/// キーの列は合計できません
pub const SUM_KEY_OVERLAP: &str = "HK-REPORT-0007";

/// 合計の列は 1 つです
pub const BAD_SUM_COUNT: &str = "HK-REPORT-0008";

/// キーの数より大きい段の見出しです
pub const BAD_LEVEL_LABEL: &str = "HK-REPORT-0009";

/// 行の種類が不正です
pub const BAD_ROW_KIND: &str = "HK-REPORT-0010";

/// 見出しの行数が多すぎます
pub const HEAD_TOO_LARGE: &str = "HK-REPORT-0011";

/// 1 ページの行数が 1 未満です
pub const PER_PAGE_TOO_SMALL: &str = "HK-REPORT-0012";

/// 1 ページの行数が多すぎます
pub const PER_PAGE_TOO_LARGE: &str = "HK-REPORT-0013";

/// 件数が違います
pub const COUNT_MISMATCH: &str = "HK-REPORT-0014";

/// ページ番号の並びが不正です
pub const BAD_PAGE_NUMBERS: &str = "HK-REPORT-0015";

/// 制御文字は幅を決められません
pub const CONTROL_CHAR: &str = "HK-REPORT-0016";

/// 幅の指定が範囲の外です
pub const BAD_WIDTH: &str = "HK-REPORT-0017";

/// 幅に入りません
pub const TEXT_TOO_WIDE: &str = "HK-REPORT-0018";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_BREAK_INSERT_TOTALS: &str = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1";
#[allow(dead_code)]
pub(crate) const LOOK_BREAK_BREAK_LEVELS: &str = "table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1";
#[allow(dead_code)]
pub(crate) const LOOK_BREAK_RUNNING_TOTAL: &str = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1";
#[allow(dead_code)]
pub(crate) const LOOK_PAGE_BREAKS: &str = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1";
#[allow(dead_code)]
pub(crate) const LOOK_PAGE_NUMBERS: &str = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1";
#[allow(dead_code)]
pub(crate) const LOOK_PAGE_CARRY: &str = "amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_BLANK_REPEATS: &str = "table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_DISPLAY_WIDTH: &str = "text|HK-REPORT-0016=0";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_FIT: &str = "text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1";
#[allow(dead_code)]
pub(crate) const LOOK_FORMAT_AMOUNT: &str = "value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1";
