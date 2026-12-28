// 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層コードのエラー番号
public enum HiercodeErrorCodes {
    /// 段の桁数の指定が不正です
    public static let badWidths = "HK-HCODE-0001"

    /// 区切り文字の指定が不正です
    public static let badSep = "HK-HCODE-0002"

    /// 使う文字の指定が不正です
    public static let badChars = "HK-HCODE-0003"

    /// コードが空です
    public static let codeEmpty = "HK-HCODE-0004"

    /// コードの長さが不正です
    public static let badCodeLength = "HK-HCODE-0005"

    /// 段の数が不正です
    public static let badLevelCount = "HK-HCODE-0006"

    /// 段の書き方が不正です
    public static let badSegment = "HK-HCODE-0007"

    /// 段が 0 です
    public static let zeroSegment = "HK-HCODE-0008"

    /// 段の数が多すぎます
    public static let tooManyLevels = "HK-HCODE-0009"

    /// 段の桁数に入りません
    public static let segmentOverflow = "HK-HCODE-0010"
}
