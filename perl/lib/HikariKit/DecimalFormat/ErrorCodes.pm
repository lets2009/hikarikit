package HikariKit::DecimalFormat::ErrorCodes;
# 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 桁数が 1〜18 の外です
use constant BAD_DIGIT_COUNT => 'HK-DEC-0001';

# 値が桁数に入りません
use constant DIGITS_OVERFLOW => 'HK-DEC-0002';

# データが空です
use constant EMPTY_DATA => 'HK-DEC-0003';

# 桁の部分が読めません
use constant BAD_DIGIT_BYTE => 'HK-DEC-0004';

# 符号が読めません
use constant BAD_SIGN => 'HK-DEC-0005';

# バイト数が多すぎます
use constant TOO_MANY_BYTES => 'HK-DEC-0006';

# 18 桁を超えます
use constant VALUE_TOO_MANY_DIGITS => 'HK-DEC-0007';

# バイト数が桁数と合いません
use constant BYTE_LENGTH_MISMATCH => 'HK-DEC-0008';

# 値が PICTURE の桁数に収まりません
use constant PICTURE_OVERFLOW => 'HK-DEC-0009';

1;
