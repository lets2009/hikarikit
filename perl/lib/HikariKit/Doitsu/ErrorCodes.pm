package HikariKit::Doitsu::ErrorCodes;
# 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# spec の書き方が不正です
use constant SPEC_SYNTAX => 'HK-DOITSU-0001';

# spec の名前が不正です
use constant BAD_SPEC_NAME => 'HK-DOITSU-0002';

# spec に fields がありません
use constant MISSING_FIELDS => 'HK-DOITSU-0003';

# fields の書き方が不正です
use constant BAD_FIELDS => 'HK-DOITSU-0004';

# fields が多すぎます
use constant TOO_MANY_FIELDS => 'HK-DOITSU-0005';

# threshold が 1〜100 の外です
use constant BAD_THRESHOLD => 'HK-DOITSU-0006';

# block の書き方が不正です
use constant BAD_BLOCK => 'HK-DOITSU-0007';

# block が多すぎます
use constant TOO_MANY_BLOCKS => 'HK-DOITSU-0008';

# max_pairs が 1〜10000000 の外です
use constant BAD_MAX_PAIRS => 'HK-DOITSU-0009';

# 比べる組の数が上限を超えています
use constant TOO_MANY_PAIRS => 'HK-DOITSU-0010';

# 列の番号が表の幅を超えています
use constant COLUMN_BEYOND_WIDTH => 'HK-DOITSU-0011';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_SCORE_PAIR => 'a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2';
use constant LOOK_SCORE_PAIR_T => 'aas';
use constant LOOK_CLUSTER_GROUP => 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
use constant LOOK_CLUSTER_GROUP_T => 'as';
use constant LOOK_CLUSTER_PAIRS => 'rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0';
use constant LOOK_CLUSTER_PAIRS_T => 'as';

1;
