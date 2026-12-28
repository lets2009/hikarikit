package HikariKit::Numtext::ErrorCodes;
# 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 文字列が長すぎます
use constant TEXT_TOO_LONG => 'HK-NTEXT-0001';

# 「¥」と「円」が両方あります
use constant CURRENCY_MARK_CONFLICT => 'HK-NTEXT-0002';

# 符号が 2 つ以上あります
use constant TOO_MANY_SIGNS => 'HK-NTEXT-0003';

# 数字として読めません
use constant NOT_A_NUMBER => 'HK-NTEXT-0004';

# 単位の順序が不正です
use constant BAD_UNIT_ORDER => 'HK-NTEXT-0005';

# 桁数が多すぎます
use constant TOO_MANY_DIGITS => 'HK-NTEXT-0006';

# 値が扱える範囲の外です
use constant VALUE_OUT_OF_RANGE => 'HK-NTEXT-0007';

# 小数点以下の桁数が 0〜18 の外です
use constant SCALE_OUT_OF_RANGE => 'HK-NTEXT-0008';

1;
