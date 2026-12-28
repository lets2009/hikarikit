package HikariKit::ComErrorCodes;
# 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 区分の番号が表にありません
use constant BAD_ENUM => 'HK-COM-0001';

# 存在しない日付です
use constant NO_SUCH_DATE => 'HK-COM-0002';

# 64 ビットの最小値は使えません
use constant INT64_MIN => 'HK-COM-0005';

1;
