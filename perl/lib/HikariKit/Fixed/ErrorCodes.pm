package HikariKit::Fixed::ErrorCodes;
# 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# CP932 に無い文字があります
use constant CHAR_NOT_IN_CP932 => 'HK-FIXED-0001';

# 幅が小さすぎます
use constant BAD_WIDTH => 'HK-FIXED-0002';

# 幅が大きすぎます
use constant WIDTH_TOO_LARGE => 'HK-FIXED-0003';

# 埋め文字が 1 文字ではありません
use constant BAD_FILL_LENGTH => 'HK-FIXED-0004';

# 埋め文字が CP932 に無い文字です
use constant FILL_NOT_IN_CP932 => 'HK-FIXED-0005';

# 値が幅・項目の長さを超えています
use constant VALUE_TOO_LONG => 'HK-FIXED-0006';

# 数の桁があふれます
use constant DIGITS_OVERFLOW => 'HK-FIXED-0007';

# 負の数は書けません
use constant NEGATIVE_NOT_ALLOWED => 'HK-FIXED-0008';

# 項目の定義が空です
use constant SPEC_EMPTY => 'HK-FIXED-0009';

# 項目が多すぎます
use constant TOO_MANY_FIELDS => 'HK-FIXED-0010';

# 項目の定義が不正です
use constant BAD_FIELD_DEFINITION => 'HK-FIXED-0011';

# レコードが長すぎます
use constant RECORD_TOO_LONG => 'HK-FIXED-0012';

# CP932 として読めません
use constant BAD_CP932_BYTES => 'HK-FIXED-0013';

# 項目の中身が種類と合いません
use constant FIELD_KIND_MISMATCH => 'HK-FIXED-0014';

# 数字の項目が数字ではありません
use constant NOT_A_NUMBER => 'HK-FIXED-0015';

# レコードの長さが定義と違います
use constant RECORD_LENGTH_MISMATCH => 'HK-FIXED-0016';

# 値が項目の種類に合いません
use constant VALUE_KIND_MISMATCH => 'HK-FIXED-0017';

# 数字の項目の値が数字ではありません
use constant VALUE_NOT_A_NUMBER => 'HK-FIXED-0018';

# 項目の名前が定義と合いません
use constant FIELD_NAME_MISMATCH => 'HK-FIXED-0019';

1;
