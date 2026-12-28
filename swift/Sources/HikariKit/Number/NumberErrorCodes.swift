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
}
