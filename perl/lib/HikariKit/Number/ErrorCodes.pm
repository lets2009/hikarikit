package HikariKit::Number::ErrorCodes;
# 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。
use strict;
use warnings;

# 検査用数字の元の桁が不正です
use constant BAD_DIGITS => 'HK-NUM-0001';

# GTIN の桁数が不正です
use constant BAD_GTIN_LENGTH => 'HK-NUM-0002';

# 公的コードの元の桁が不正です
use constant BAD_PUBLIC_CODE_BODY => 'HK-NUM-0003';

# 電話番号として整形できません
use constant CANNOT_FORMAT_PHONE => 'HK-NUM-0004';

# 郵便番号として整形できません
use constant CANNOT_FORMAT_POSTAL => 'HK-NUM-0005';


# エラーの文に足す引数の指定（内部用。HikariKit::ComErrorDetail に渡す）
use constant LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT => 'body|HK-NUM-0001=0';
use constant LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT_T => 's';
use constant LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT => 'body|HK-NUM-0001=0';
use constant LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT_T => 's';
use constant LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT => 'body|HK-NUM-0001=0 HK-NUM-0002=0';
use constant LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT_T => 's';
use constant LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT => 'body|HK-NUM-0001=0';
use constant LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT_T => 's';
use constant LOOK_PHONE_NUMBERS_FORMAT_PHONE => 'input|HK-NUM-0004=0';
use constant LOOK_PHONE_NUMBERS_FORMAT_PHONE_T => 's';
use constant LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE => 'input|HK-NUM-0005=0';
use constant LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE_T => 's';
use constant LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT => 'body|HK-NUM-0003=0';
use constant LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT_T => 's';
use constant LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT => 'body|HK-NUM-0003=0';
use constant LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT_T => 's';
use constant LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT => 'body|HK-NUM-0003=0';
use constant LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT_T => 's';

1;
