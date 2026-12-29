package HikariKit::Nayose::ErrorCodes;
# 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# flags が 0〜255 の外です
use constant BAD_FLAGS => 'HK-NAYOSE-0001';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_NAYOSE_NORMALIZE_TEXT => 'input,flags=|HK-NAYOSE-0001=1';
use constant LOOK_NAYOSE_NORMALIZE_TEXT_T => 'si';
use constant LOOK_NAYOSE_NORMALIZE_COMPANY => 'input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1';
use constant LOOK_NAYOSE_NORMALIZE_COMPANY_T => 'sii';
use constant LOOK_NAYOSE_NORMALIZE_PERSON => 'input,flags=|HK-NAYOSE-0001=1';
use constant LOOK_NAYOSE_NORMALIZE_PERSON_T => 'si';
use constant LOOK_NAYOSE_NORMALIZE_KANA => 'input,flags=|HK-NAYOSE-0001=1';
use constant LOOK_NAYOSE_NORMALIZE_KANA_T => 'si';
use constant LOOK_NAYOSE_NORMALIZE_ADDRESS => 'input,flags=|HK-NAYOSE-0001=1';
use constant LOOK_NAYOSE_NORMALIZE_ADDRESS_T => 'si';

1;
