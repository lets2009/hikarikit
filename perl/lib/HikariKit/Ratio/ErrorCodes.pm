package HikariKit::Ratio::ErrorCodes;
# 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 負の値は使えません
use constant NEGATIVE_VALUE => 'HK-RATIO-0001';

# 2 つの一覧の件数が違います
use constant COUNT_MISMATCH => 'HK-RATIO-0002';

# 表の行の列が足りません
use constant ROW_TOO_SHORT => 'HK-RATIO-0003';

# 期の書き方が正しくありません
use constant BAD_PERIOD_TEXT => 'HK-RATIO-0004';

# 期の月が 1〜12 の外です
use constant BAD_PERIOD_MONTH => 'HK-RATIO-0005';

# 期の書き方がそろっていません
use constant PERIOD_STYLE_MIXED => 'HK-RATIO-0006';

# 同じ期が 2 回あります
use constant DUPLICATE_PERIOD => 'HK-RATIO-0007';

# 遡る期数が 1〜1200 の外です
use constant BAD_LAG => 'HK-RATIO-0008';

# 移動平均の窓が 1〜100000 の外です
use constant BAD_WINDOW => 'HK-RATIO-0009';

# 基準の位置が正しくありません
use constant BAD_BASE_POSITION => 'HK-RATIO-0010';

# 0000 年は扱えません
use constant YEAR_ZERO => 'HK-RATIO-0011';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_RATE_PERCENT => 'numer,denom,unit=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4';
use constant LOOK_RATE_PERCENT_T => 'ssiii';
use constant LOOK_RATE_SHARE => 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
use constant LOOK_RATE_SHARE_T => 'aii';
use constant LOOK_RATE_SHARE_FIT => 'values,digits=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-RATIO-0001=0';
use constant LOOK_RATE_SHARE_FIT_T => 'ai';
use constant LOOK_RATE_GROWTH => 'current,previous,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=2 HK-COM-0001=3';
use constant LOOK_RATE_GROWTH_T => 'ssii';
use constant LOOK_RATE_ACHIEVEMENT => 'actual,target,cap,digits=,mode=|HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-BIZ-0016=3 HK-COM-0001=4 HK-RATIO-0001=0.1.2';
use constant LOOK_RATE_ACHIEVEMENT_T => 'sssii';
use constant LOOK_RATE_CONTRIBUTION => 'current,previous,kind=,digits=,mode=|HK-BIZ-0008=0.1 HK-BIZ-0011=0.1 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-RATIO-0002=0.1';
use constant LOOK_RATE_CONTRIBUTION_T => 'aaiii';
use constant LOOK_RATE_SERIES_CHANGE => 'table,lag=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=3 HK-RATIO-0003=0 HK-RATIO-0004=0 HK-RATIO-0007=0 HK-RATIO-0008=1';
use constant LOOK_RATE_SERIES_CHANGE_T => 'aiii';
use constant LOOK_SERIES_MOVING_AVERAGE => 'values,window=,partial=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=3 HK-COM-0001=2.4 HK-RATIO-0009=1';
use constant LOOK_SERIES_MOVING_AVERAGE_T => 'aiiii';
use constant LOOK_SERIES_CUMULATIVE => 'values|HK-BIZ-0008=0 HK-BIZ-0011=0';
use constant LOOK_SERIES_CUMULATIVE_T => 'a';
use constant LOOK_SERIES_CUMULATIVE_SHARE => 'values,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=1 HK-COM-0001=2';
use constant LOOK_SERIES_CUMULATIVE_SHARE_T => 'aii';
use constant LOOK_SERIES_INDEX => 'values,base_pos=,digits=,mode=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0016=2 HK-COM-0001=3 HK-RATIO-0010=0.1';
use constant LOOK_SERIES_INDEX_T => 'aiii';

1;
