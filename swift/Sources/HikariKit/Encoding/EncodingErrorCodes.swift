// 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字コードのエラー番号
public enum EncodingErrorCodes {
    /// 置き換え表の書き方が不正です
    public static let badReplaceTable = "HK-ENC-0001"

    /// 表の項目が多すぎます
    public static let tableTooLarge = "HK-ENC-0002"

    /// UTF-8 として読めないバイトがあります
    public static let badUtf8 = "HK-ENC-0003"

    /// UTF-16 として読めないバイトがあります
    public static let badUtf16 = "HK-ENC-0004"

    /// 先頭に BOM がありません
    public static let noBom = "HK-ENC-0005"

    /// 変換できない文字があります
    public static let charNotConvertible = "HK-ENC-0006"

    /// 読めないバイトがあります
    public static let badBytes = "HK-ENC-0007"

    /// 変換表の書き方が不正です
    public static let badConversionTable = "HK-ENC-0008"
}
