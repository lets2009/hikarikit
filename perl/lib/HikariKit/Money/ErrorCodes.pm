package HikariKit::Money::ErrorCodes;
# 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 金額が扱える範囲の外です
use constant AMOUNT_OUT_OF_RANGE => 'HK-MONEY-0001';

# 税率が 0〜100 の外です
use constant RATE_OUT_OF_RANGE => 'HK-MONEY-0002';

# 割る数が 0 以下です
use constant DENOMINATOR_NOT_POSITIVE => 'HK-MONEY-0003';

# 漢数字・大字にできる範囲の外です
use constant KANJI_OUT_OF_RANGE => 'HK-MONEY-0004';

# 領収書の金額が扱える範囲の外です
use constant RECEIPT_AMOUNT_OUT_OF_RANGE => 'HK-MONEY-0005';

# 表の欄が整数ではありません
use constant CELL_NOT_INTEGER => 'HK-MONEY-0006';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_TAX_ROUND => 'numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1';
use constant LOOK_TAX_ROUND_T => 'iii';
use constant LOOK_TAX_TAX_OF_NET => 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
use constant LOOK_TAX_TAX_OF_NET_T => 'iii';
use constant LOOK_TAX_GROSS_OF_NET => 'net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
use constant LOOK_TAX_GROSS_OF_NET_T => 'iii';
use constant LOOK_TAX_TAX_IN_GROSS => 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
use constant LOOK_TAX_TAX_IN_GROSS_T => 'iii';
use constant LOOK_TAX_NET_OF_GROSS => 'gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1';
use constant LOOK_TAX_NET_OF_GROSS_T => 'iii';
use constant LOOK_TAX_INVOICE => 'lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0';
use constant LOOK_TAX_INVOICE_T => 'abi';
use constant LOOK_KANJI_NUMBERS_TO_KANJI => 'number|HK-MONEY-0004=0';
use constant LOOK_KANJI_NUMBERS_TO_KANJI_T => 'i';
use constant LOOK_KANJI_NUMBERS_TO_DAIJI => 'number|HK-MONEY-0004=0';
use constant LOOK_KANJI_NUMBERS_TO_DAIJI_T => 'i';
use constant LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT => 'number|HK-MONEY-0005=0';
use constant LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT_T => 'i';
use constant LOOK_KANJI_NUMBERS_WITH_COMMAS => 'number|HK-COM-0005=0';
use constant LOOK_KANJI_NUMBERS_WITH_COMMAS_T => 'i';

1;
