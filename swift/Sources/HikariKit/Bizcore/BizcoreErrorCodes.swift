// 共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 共通の部品のエラー番号
public enum BizcoreErrorCodes {
    /// 答えが 64 ビットの整数に入りません
    public static let int64Overflow = "HK-BIZ-0001"

    /// 割る数が 0 以下です
    public static let badDivisor = "HK-BIZ-0002"

    /// 答えが扱える範囲の外です
    public static let answerOutOfRange = "HK-BIZ-0003"

    /// 負の数の平方根は求められません
    public static let negativeSqrt = "HK-BIZ-0004"

    /// 整数として読めません
    public static let notInteger = "HK-BIZ-0005"

    /// 整数が決められた範囲の外です
    public static let integerNotAllowed = "HK-BIZ-0006"

    /// 整数が大きすぎます
    public static let integerTooLarge = "HK-BIZ-0007"

    /// 小数として読めません
    public static let notDecimal = "HK-BIZ-0008"

    /// 小数点以下の桁が多すぎます
    public static let tooManyDecimals = "HK-BIZ-0009"

    /// 整数部の桁が多すぎます
    public static let tooManyIntDigits = "HK-BIZ-0010"

    /// 小数の桁が多すぎます
    public static let decimalTooLong = "HK-BIZ-0011"

    /// spec の小数の指定が不正です
    public static let badDecimalSpec = "HK-BIZ-0012"

    /// 値が大きすぎます
    public static let valueTooLarge = "HK-BIZ-0013"

    /// 件数が多すぎます
    public static let tooManyItems = "HK-BIZ-0014"

    /// 表の行が多すぎます
    public static let tooManyRows = "HK-BIZ-0015"

    /// 小数点以下の桁数の指定が 0〜9 の外です
    public static let badDigits = "HK-BIZ-0016"

    /// spec の書き方が不正です
    public static let specSyntax = "HK-BIZ-0017"

    /// spec の名前が不正です
    public static let specUnknownName = "HK-BIZ-0018"

    /// spec に必要な名前がありません
    public static let specMissingName = "HK-BIZ-0019"
}
