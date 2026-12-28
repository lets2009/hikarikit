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
