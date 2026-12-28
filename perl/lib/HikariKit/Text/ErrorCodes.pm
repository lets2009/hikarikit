package HikariKit::Text::ErrorCodes;
# 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 全銀フォーマットで使えない文字です
use constant CHAR_NOT_ZENGIN => 'HK-TEXT-0001';

# 同じ種類の略語が 2 回あります
use constant DUPLICATE_ABBREVIATION => 'HK-TEXT-0002';

1;
