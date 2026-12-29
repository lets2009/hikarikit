package HikariKit::Report::ErrorCodes;
# 帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 列番号の指定が不正です
use constant BAD_COLUMN_LIST => 'HK-REPORT-0001';

# 行の列数がそろっていません
use constant RAGGED_ROWS => 'HK-REPORT-0002';

# 列がありません
use constant NO_COLUMNS => 'HK-REPORT-0003';

# 列番号が列数を超えています
use constant COLUMN_OUT_OF_TABLE => 'HK-REPORT-0004';

# キーが多すぎます
use constant TOO_MANY_KEYS => 'HK-REPORT-0005';

# 見出しの列の指定が不正です
use constant BAD_LABEL_COLUMN => 'HK-REPORT-0006';

# キーの列は合計できません
use constant SUM_KEY_OVERLAP => 'HK-REPORT-0007';

# 合計の列は 1 つです
use constant BAD_SUM_COUNT => 'HK-REPORT-0008';

# キーの数より大きい段の見出しです
use constant BAD_LEVEL_LABEL => 'HK-REPORT-0009';

# 行の種類が不正です
use constant BAD_ROW_KIND => 'HK-REPORT-0010';

# 見出しの行数が多すぎます
use constant HEAD_TOO_LARGE => 'HK-REPORT-0011';

# 1 ページの行数が 1 未満です
use constant PER_PAGE_TOO_SMALL => 'HK-REPORT-0012';

# 1 ページの行数が多すぎます
use constant PER_PAGE_TOO_LARGE => 'HK-REPORT-0013';

# 件数が違います
use constant COUNT_MISMATCH => 'HK-REPORT-0014';

# ページ番号の並びが不正です
use constant BAD_PAGE_NUMBERS => 'HK-REPORT-0015';

# 制御文字は幅を決められません
use constant CONTROL_CHAR => 'HK-REPORT-0016';

# 幅の指定が範囲の外です
use constant BAD_WIDTH => 'HK-REPORT-0017';

# 幅に入りません
use constant TEXT_TOO_WIDE => 'HK-REPORT-0018';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_BREAK_INSERT_TOTALS => 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1';
use constant LOOK_BREAK_INSERT_TOTALS_T => 'as';
use constant LOOK_BREAK_BREAK_LEVELS => 'table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1';
use constant LOOK_BREAK_BREAK_LEVELS_T => 'as';
use constant LOOK_BREAK_RUNNING_TOTAL => 'table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1';
use constant LOOK_BREAK_RUNNING_TOTAL_T => 'as';
use constant LOOK_PAGE_BREAKS => 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';
use constant LOOK_PAGE_BREAKS_T => 'ais';
use constant LOOK_PAGE_NUMBERS => 'kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1';
use constant LOOK_PAGE_NUMBERS_T => 'ais';
use constant LOOK_PAGE_CARRY => 'amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1';
use constant LOOK_PAGE_CARRY_T => 'aa';
use constant LOOK_FORMAT_BLANK_REPEATS => 'table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0';
use constant LOOK_FORMAT_BLANK_REPEATS_T => 'as';
use constant LOOK_FORMAT_DISPLAY_WIDTH => 'text|HK-REPORT-0016=0';
use constant LOOK_FORMAT_DISPLAY_WIDTH_T => 's';
use constant LOOK_FORMAT_FIT => 'text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1';
use constant LOOK_FORMAT_FIT_T => 'siii';
use constant LOOK_FORMAT_AMOUNT => 'value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1';
use constant LOOK_FORMAT_AMOUNT_T => 'siibb';

1;
