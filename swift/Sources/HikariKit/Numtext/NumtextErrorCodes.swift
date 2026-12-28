// 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 数の書き方のエラー番号
public enum NumtextErrorCodes {
    /// 文字列が長すぎます
    public static let textTooLong = "HK-NTEXT-0001"

    /// 「¥」と「円」が両方あります
    public static let currencyMarkConflict = "HK-NTEXT-0002"

    /// 符号が 2 つ以上あります
    public static let tooManySigns = "HK-NTEXT-0003"

    /// 数字として読めません
    public static let notANumber = "HK-NTEXT-0004"

    /// 単位の順序が不正です
    public static let badUnitOrder = "HK-NTEXT-0005"

    /// 桁数が多すぎます
    public static let tooManyDigits = "HK-NTEXT-0006"

    /// 値が扱える範囲の外です
    public static let valueOutOfRange = "HK-NTEXT-0007"

    /// 小数点以下の桁数が 0〜18 の外です
    public static let scaleOutOfRange = "HK-NTEXT-0008"
}
