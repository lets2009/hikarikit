package HikariKit::Encoding::ErrorCodes;
# 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 置き換え表の書き方が不正です
use constant BAD_REPLACE_TABLE => 'HK-ENC-0001';

# 表の項目が多すぎます
use constant TABLE_TOO_LARGE => 'HK-ENC-0002';

# UTF-8 として読めないバイトがあります
use constant BAD_UTF8 => 'HK-ENC-0003';

# UTF-16 として読めないバイトがあります
use constant BAD_UTF16 => 'HK-ENC-0004';

# 先頭に BOM がありません
use constant NO_BOM => 'HK-ENC-0005';

# 変換できない文字があります
use constant CHAR_NOT_CONVERTIBLE => 'HK-ENC-0006';

# 読めないバイトがあります
use constant BAD_BYTES => 'HK-ENC-0007';

# 変換表の書き方が不正です
use constant BAD_CONVERSION_TABLE => 'HK-ENC-0008';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_CONVERT_APPLY_REPLACE_TABLE => 'input,map|HK-ENC-0001=1';
use constant LOOK_CONVERT_APPLY_REPLACE_TABLE_T => 'ss';
use constant LOOK_UTF8_DECODE => 'data|HK-ENC-0003=0';
use constant LOOK_UTF8_DECODE_T => 'y';
use constant LOOK_UTF16_ENCODE => 'input,endian=,bom=|HK-COM-0001=1';
use constant LOOK_UTF16_ENCODE_T => 'sib';
use constant LOOK_UTF16_DECODE => 'data,endian=|HK-COM-0001=1 HK-ENC-0004=0 HK-ENC-0005=0';
use constant LOOK_UTF16_DECODE_T => 'yi';
use constant LOOK_CP932_ENCODE => 'input,on_error=,map|HK-COM-0001=1 HK-ENC-0001=2 HK-ENC-0006=0';
use constant LOOK_CP932_ENCODE_T => 'sis';
use constant LOOK_CP932_FIND_UNCONVERTIBLE => 'input,map|HK-ENC-0001=1';
use constant LOOK_CP932_FIND_UNCONVERTIBLE_T => 'ss';
use constant LOOK_CP932_DECODE => 'data,on_error=|HK-COM-0001=1 HK-ENC-0007=0';
use constant LOOK_CP932_DECODE_T => 'yi';
use constant LOOK_EBCDIC_ENCODE => 'input,ccsid=,on_error=|HK-COM-0001=1.2 HK-ENC-0006=0';
use constant LOOK_EBCDIC_ENCODE_T => 'sii';
use constant LOOK_EBCDIC_DECODE => 'data,ccsid=,on_error=|HK-COM-0001=1.2';
use constant LOOK_EBCDIC_DECODE_T => 'yii';
use constant LOOK_EBCDIC_FIND_UNCONVERTIBLE => 'input,ccsid=|HK-COM-0001=1';
use constant LOOK_EBCDIC_FIND_UNCONVERTIBLE_T => 'si';
use constant LOOK_EBCDIC_IS_VALID => 'data,ccsid=|HK-COM-0001=1';
use constant LOOK_EBCDIC_IS_VALID_T => 'yi';
use constant LOOK_CUSTOM_CHECK_TABLE => 'table|HK-ENC-0008=0';
use constant LOOK_CUSTOM_CHECK_TABLE_T => 's';
use constant LOOK_CUSTOM_ENCODE => 'input,table,on_error=|HK-COM-0001=2 HK-ENC-0008=1';
use constant LOOK_CUSTOM_ENCODE_T => 'ssi';
use constant LOOK_CUSTOM_DECODE => 'data,table,on_error=|HK-COM-0001=2 HK-ENC-0007=0.1 HK-ENC-0008=1';
use constant LOOK_CUSTOM_DECODE_T => 'ysi';

1;
