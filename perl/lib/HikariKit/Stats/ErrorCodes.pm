package HikariKit::Stats::ErrorCodes;
# 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 分位の位置が正しくありません
use constant BAD_QUANTILE_POSITION => 'HK-STATS-0001';

# 2 つの一覧の件数が違います
use constant COUNT_MISMATCH => 'HK-STATS-0002';

# 重みが負です
use constant NEGATIVE_WEIGHT => 'HK-STATS-0003';

1;
