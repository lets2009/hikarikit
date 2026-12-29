package HikariKit::Delta::ErrorCodes;
# 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 比べる列がキーの列と重なっています
use constant COLS_OVERLAP_KEY => 'HK-DELTA-0001';

# 同じキーの行があります
use constant DUPLICATE_KEY => 'HK-DELTA-0002';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_DIFF_DIFF => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_DIFF_T => 'aas';
use constant LOOK_DIFF_ADDED => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_ADDED_T => 'aas';
use constant LOOK_DIFF_DELETED => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_DELETED_T => 'aas';
use constant LOOK_DIFF_CHANGED_ROWS => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_CHANGED_ROWS_T => 'aas';
use constant LOOK_DIFF_SUMMARY => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_SUMMARY_T => 'aas';
use constant LOOK_DIFF_CHANGED_COLUMNS => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_CHANGED_COLUMNS_T => 'aas';
use constant LOOK_DIFF_IS_SAME => 'before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2';
use constant LOOK_DIFF_IS_SAME_T => 'aas';

1;
