// 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 10 進の形式（パック・ゾーン）のエラー番号
public enum DecimalFormatErrorCodes {
    /// 桁数が 1〜18 の外です
    public static let badDigitCount = "HK-DEC-0001"

    /// 値が桁数に入りません
    public static let digitsOverflow = "HK-DEC-0002"

    /// データが空です
    public static let emptyData = "HK-DEC-0003"

    /// 桁の部分が読めません
    public static let badDigitByte = "HK-DEC-0004"

    /// 符号が読めません
    public static let badSign = "HK-DEC-0005"

    /// バイト数が多すぎます
    public static let tooManyBytes = "HK-DEC-0006"

    /// 18 桁を超えます
    public static let valueTooManyDigits = "HK-DEC-0007"

    /// バイト数が桁数と合いません
    public static let byteLengthMismatch = "HK-DEC-0008"

    /// 値が PICTURE の桁数に収まりません
    public static let pictureOverflow = "HK-DEC-0009"
}
