package HikariKit::Delta::ErrorCodes;
# 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 比べる列がキーの列と重なっています
use constant COLS_OVERLAP_KEY => 'HK-DELTA-0001';

# 同じキーの行があります
use constant DUPLICATE_KEY => 'HK-DELTA-0002';

1;
