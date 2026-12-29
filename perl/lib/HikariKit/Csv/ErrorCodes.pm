package HikariKit::Csv::ErrorCodes;
# CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 引用符が閉じていません
use constant UNCLOSED_QUOTE => 'HK-CSV-0001';

# 閉じ引用符のあとに余計な文字があります
use constant TEXT_AFTER_QUOTE => 'HK-CSV-0002';

# 行が多すぎます
use constant TOO_MANY_RECORDS => 'HK-CSV-0003';

# 1 件ではありません
use constant NOT_ONE_RECORD => 'HK-CSV-0004';

# 1 行ではありません
use constant NOT_ONE_ROW => 'HK-CSV-0005';

# flags が 0〜3 の外です
use constant BAD_FLAGS => 'HK-CSV-0006';

# 項目の数が負です
use constant NEGATIVE_COLUMN_COUNT => 'HK-CSV-0007';

# 行・列が 1 より小さいです
use constant ROW_COL_TOO_SMALL => 'HK-CSV-0008';

# 列が XFD（16384 列目）を超えています
use constant COLUMN_BEYOND_XFD => 'HK-CSV-0009';

# 列名の書き方が不正です
use constant BAD_COLUMN_NAME => 'HK-CSV-0010';

# 列番号が 1 より小さいです
use constant COLUMN_NUMBER_TOO_SMALL => 'HK-CSV-0011';

# 行番号が不正です
use constant BAD_ROW_NUMBER => 'HK-CSV-0012';

# 行が 1048576 を超えています
use constant ROW_BEYOND_LIMIT => 'HK-CSV-0013';

# 範囲の書き方が不正です
use constant BAD_RANGE => 'HK-CSV-0014';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_LINE_QUOTE_FIELD => 'input,delim=,mode=|HK-COM-0001=1.2';
use constant LOOK_LINE_QUOTE_FIELD_T => 'sii';
use constant LOOK_LINE_PARSE_RECORD => 'text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0';
use constant LOOK_LINE_PARSE_RECORD_T => 'si';
use constant LOOK_LINE_FORMAT_RECORD => 'fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0';
use constant LOOK_LINE_FORMAT_RECORD_T => 'aii';
use constant LOOK_SHEET_PARSE => 'text,delim=,bom=|HK-COM-0001=1';
use constant LOOK_SHEET_PARSE_T => 'sib';
use constant LOOK_SHEET_FORMAT => 'table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4';
use constant LOOK_SHEET_FORMAT_T => 'aiiii';
use constant LOOK_SHEET_RECORD_COUNT => 'text,delim=|HK-COM-0001=1 HK-CSV-0002=0';
use constant LOOK_SHEET_RECORD_COUNT_T => 'si';
use constant LOOK_SHEET_COLUMN_COUNTS => 'text,delim=|HK-COM-0001=1';
use constant LOOK_SHEET_COLUMN_COUNTS_T => 'si';
use constant LOOK_SHEET_CHECK_COLUMNS => 'text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2';
use constant LOOK_SHEET_CHECK_COLUMNS_T => 'sii';
use constant LOOK_SHEET_GET_CELL => 'text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3';
use constant LOOK_SHEET_GET_CELL_T => 'siii';
use constant LOOK_CELL_COLUMN_TO_NUMBER => 'name|HK-CSV-0009=0 HK-CSV-0010=0';
use constant LOOK_CELL_COLUMN_TO_NUMBER_T => 's';
use constant LOOK_CELL_NUMBER_TO_COLUMN => 'n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0';
use constant LOOK_CELL_NUMBER_TO_COLUMN_T => 'i';
use constant LOOK_CELL_PARSE_REF => 'ref|HK-CSV-0010=0 HK-CSV-0012=0';
use constant LOOK_CELL_PARSE_REF_T => 's';
use constant LOOK_CELL_FORMAT_REF => 'col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1';
use constant LOOK_CELL_FORMAT_REF_T => 'iii';
use constant LOOK_CELL_PARSE_RANGE => 'range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0';
use constant LOOK_CELL_PARSE_RANGE_T => 's';

1;
