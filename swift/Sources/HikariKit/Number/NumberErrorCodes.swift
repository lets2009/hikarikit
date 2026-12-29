// 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 番号のエラー番号
public enum NumberErrorCodes {
    /// 検査用数字の元の桁が不正です
    public static let badDigits = "HK-NUM-0001"

    /// GTIN の桁数が不正です
    public static let badGtinLength = "HK-NUM-0002"

    /// 公的コードの元の桁が不正です
    public static let badPublicCodeBody = "HK-NUM-0003"

    /// 電話番号として整形できません
    public static let cannotFormatPhone = "HK-NUM-0004"

    /// 郵便番号として整形できません
    public static let cannotFormatPostal = "HK-NUM-0005"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_CHECK_DIGITS_MY_NUMBER_CHECK_DIGIT = "body|HK-NUM-0001=0"
    static let LOOK_CHECK_DIGITS_CORPORATE_NUMBER_CHECK_DIGIT = "body|HK-NUM-0001=0"
    static let LOOK_CHECK_DIGITS_GTIN_CHECK_DIGIT = "body|HK-NUM-0001=0 HK-NUM-0002=0"
    static let LOOK_CHECK_DIGITS_LUHN_CHECK_DIGIT = "body|HK-NUM-0001=0"
    static let LOOK_PHONE_NUMBERS_FORMAT_PHONE = "input|HK-NUM-0004=0"
    static let LOOK_PHONE_NUMBERS_FORMAT_POSTAL_CODE = "input|HK-NUM-0005=0"
    static let LOOK_PUBLIC_CODES_LOCAL_GOVERNMENT_CODE_CHECK_DIGIT = "body|HK-NUM-0003=0"
    static let LOOK_PUBLIC_CODES_SCHOOL_CODE_CHECK_DIGIT = "body|HK-NUM-0003=0"
    static let LOOK_PUBLIC_CODES_INSURER_NUMBER_CHECK_DIGIT = "body|HK-NUM-0003=0"
}
