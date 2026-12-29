//! 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 検査用数字の元の桁が不正です
pub const BAD_DIGITS: &str = "HK-NUM-0001";

/// GTIN の桁数が不正です
pub const BAD_GTIN_LENGTH: &str = "HK-NUM-0002";

/// 公的コードの元の桁が不正です
pub const BAD_PUBLIC_CODE_BODY: &str = "HK-NUM-0003";

/// 電話番号として整形できません
pub const CANNOT_FORMAT_PHONE: &str = "HK-NUM-0004";

/// 郵便番号として整形できません
pub const CANNOT_FORMAT_POSTAL: &str = "HK-NUM-0005";

// エラーの文に足す引数の指定（内部用。crate::com_error_detail の look に渡す）
#[allow(dead_code)]
pub(crate) const LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT: &str = "body|HK-NUM-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT: &str = "body|HK-NUM-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT: &str = "body|HK-NUM-0001=0 HK-NUM-0002=0";
#[allow(dead_code)]
pub(crate) const LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT: &str = "body|HK-NUM-0001=0";
#[allow(dead_code)]
pub(crate) const LOOK_PHONE_NUMBERS_FORMAT_PHONE: &str = "input|HK-NUM-0004=0";
#[allow(dead_code)]
pub(crate) const LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE: &str = "input|HK-NUM-0005=0";
#[allow(dead_code)]
pub(crate) const LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT: &str = "body|HK-NUM-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT: &str = "body|HK-NUM-0003=0";
#[allow(dead_code)]
pub(crate) const LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT: &str = "body|HK-NUM-0003=0";
