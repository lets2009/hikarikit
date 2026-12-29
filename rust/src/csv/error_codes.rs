//! CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 引用符が閉じていません
pub const UNCLOSED_QUOTE: &str = "HK-CSV-0001";

/// 閉じ引用符のあとに余計な文字があります
pub const TEXT_AFTER_QUOTE: &str = "HK-CSV-0002";

/// 行が多すぎます
pub const TOO_MANY_RECORDS: &str = "HK-CSV-0003";

/// 1 件ではありません
pub const NOT_ONE_RECORD: &str = "HK-CSV-0004";

/// 1 行ではありません
pub const NOT_ONE_ROW: &str = "HK-CSV-0005";

/// flags が 0〜3 の外です
pub const BAD_FLAGS: &str = "HK-CSV-0006";

/// 項目の数が負です
pub const NEGATIVE_COLUMN_COUNT: &str = "HK-CSV-0007";

/// 行・列が 1 より小さいです
pub const ROW_COL_TOO_SMALL: &str = "HK-CSV-0008";

/// 列が XFD（16384 列目）を超えています
pub const COLUMN_BEYOND_XFD: &str = "HK-CSV-0009";

/// 列名の書き方が不正です
pub const BAD_COLUMN_NAME: &str = "HK-CSV-0010";

/// 列番号が 1 より小さいです
pub const COLUMN_NUMBER_TOO_SMALL: &str = "HK-CSV-0011";

/// 行番号が不正です
pub const BAD_ROW_NUMBER: &str = "HK-CSV-0012";

/// 行が 1048576 を超えています
pub const ROW_BEYOND_LIMIT: &str = "HK-CSV-0013";

/// 範囲の書き方が不正です
pub const BAD_RANGE: &str = "HK-CSV-0014";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_LINE_QUOTE_FIELD: &str = "input,delim=,mode=|HK-COM-0001=1.2";
#[allow(dead_code)]
pub(crate) const LOOK_LINE_PARSE_RECORD: &str = "text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_LINE_FORMAT_RECORD: &str = "fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_PARSE: &str = "text,delim=,bom=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_FORMAT: &str = "table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_RECORD_COUNT: &str = "text,delim=|HK-COM-0001=1 HK-CSV-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_COLUMN_COUNTS: &str = "text,delim=|HK-COM-0001=1";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_CHECK_COLUMNS: &str = "text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2";
#[allow(dead_code)]
pub(crate) const LOOK_SHEET_GET_CELL: &str = "text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3";
#[allow(dead_code)]
pub(crate) const LOOK_CELL_COLUMN_TO_NUMBER: &str = "name|HK-CSV-0009=0 HK-CSV-0010=0";
#[allow(dead_code)]
pub(crate) const LOOK_CELL_NUMBER_TO_COLUMN: &str = "n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0";
#[allow(dead_code)]
pub(crate) const LOOK_CELL_PARSE_REF: &str = "ref|HK-CSV-0010=0 HK-CSV-0012=0";
#[allow(dead_code)]
pub(crate) const LOOK_CELL_FORMAT_REF: &str = "col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1";
#[allow(dead_code)]
pub(crate) const LOOK_CELL_PARSE_RANGE: &str = "range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0";
