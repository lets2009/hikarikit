package HikariKit::TextCheck::ErrorCodes;
# 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# flags の値が範囲の外です
use constant BAD_FLAGS => 'HK-TCHK-0001';

# 1 文字ではありません
use constant NOT_ONE_CHAR => 'HK-TCHK-0002';

# 水準が 1・2 以外です
use constant BAD_LEVEL => 'HK-TCHK-0003';

# 郵便番号の形ではありません
use constant BAD_POSTAL_FORMAT => 'HK-TCHK-0004';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_KIND_IS_ZENKAKU_KANA => 'input,flags=|HK-TCHK-0001=1';
use constant LOOK_KIND_IS_ZENKAKU_KANA_T => 'si';
use constant LOOK_KIND_IS_HANKAKU_KANA => 'input,flags=|HK-TCHK-0001=1';
use constant LOOK_KIND_IS_HANKAKU_KANA_T => 'si';
use constant LOOK_KIND_IS_HIRAGANA => 'input,flags=|HK-TCHK-0001=1';
use constant LOOK_KIND_IS_HIRAGANA_T => 'si';
use constant LOOK_KIND_IS_ALNUM => 'input,width=|HK-COM-0001=1';
use constant LOOK_KIND_IS_ALNUM_T => 'si';
use constant LOOK_KIND_IS_DIGITS => 'input,width=|HK-COM-0001=1';
use constant LOOK_KIND_IS_DIGITS_T => 'si';
use constant LOOK_KIND_JIS_LEVEL => 'char|HK-TCHK-0002=0';
use constant LOOK_KIND_JIS_LEVEL_T => 's';
use constant LOOK_KIND_IS_JIS_X0208 => 'input,max_level=,single_byte=|HK-TCHK-0003=1';
use constant LOOK_KIND_IS_JIS_X0208_T => 'sib';
use constant LOOK_KIND_FIND_CONTROL => 'input,flags=|HK-TCHK-0001=1';
use constant LOOK_KIND_FIND_CONTROL_T => 'si';
use constant LOOK_KIND_IS_POSTAL_CODE => 'input,style=|HK-COM-0001=1';
use constant LOOK_KIND_IS_POSTAL_CODE_T => 'si';
use constant LOOK_KIND_FORMAT_POSTAL_CODE => 'input,hyphen=|HK-TCHK-0004=0';
use constant LOOK_KIND_FORMAT_POSTAL_CODE_T => 'sb';
use constant LOOK_KIND_IS_KANA_NAME => 'input,kind=,sep=|HK-COM-0001=1.2';
use constant LOOK_KIND_IS_KANA_NAME_T => 'sii';
use constant LOOK_CLEAN_TRIM => 'input,scope=,mode=|HK-COM-0001=1.2';
use constant LOOK_CLEAN_TRIM_T => 'sii';
use constant LOOK_CLEAN_SQUEEZE_SPACES => 'input,scope=,keep=|HK-COM-0001=1.2';
use constant LOOK_CLEAN_SQUEEZE_SPACES_T => 'sii';
use constant LOOK_CLEAN_NORMALIZE_NEWLINE => 'input,style=|HK-COM-0001=1';
use constant LOOK_CLEAN_NORMALIZE_NEWLINE_T => 'si';
use constant LOOK_CLEAN_REMOVE_CONTROL => 'input,flags=|HK-TCHK-0001=1';
use constant LOOK_CLEAN_REMOVE_CONTROL_T => 'si';

1;
