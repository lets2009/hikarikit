package HikariKit::Hiercode::ErrorCodes;
# 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 段の桁数の指定が不正です
use constant BAD_WIDTHS => 'HK-HCODE-0001';

# 区切り文字の指定が不正です
use constant BAD_SEP => 'HK-HCODE-0002';

# 使う文字の指定が不正です
use constant BAD_CHARS => 'HK-HCODE-0003';

# コードが空です
use constant CODE_EMPTY => 'HK-HCODE-0004';

# コードの長さが不正です
use constant BAD_CODE_LENGTH => 'HK-HCODE-0005';

# 段の数が不正です
use constant BAD_LEVEL_COUNT => 'HK-HCODE-0006';

# 段の書き方が不正です
use constant BAD_SEGMENT => 'HK-HCODE-0007';

# 段が 0 です
use constant ZERO_SEGMENT => 'HK-HCODE-0008';

# 段の数が多すぎます
use constant TOO_MANY_LEVELS => 'HK-HCODE-0009';

# 段の桁数に入りません
use constant SEGMENT_OVERFLOW => 'HK-HCODE-0010';

1;
