package HikariKit::Nayose::ErrorCodes;
# 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# flags が 0〜255 の外です
use constant BAD_FLAGS => 'HK-NAYOSE-0001';

1;
