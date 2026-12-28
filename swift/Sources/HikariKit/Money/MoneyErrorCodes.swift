// 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 金額のエラー番号
public enum MoneyErrorCodes {
    /// 金額が扱える範囲の外です
    public static let amountOutOfRange = "HK-MONEY-0001"

    /// 税率が 0〜100 の外です
    public static let rateOutOfRange = "HK-MONEY-0002"

    /// 割る数が 0 以下です
    public static let denominatorNotPositive = "HK-MONEY-0003"

    /// 漢数字・大字にできる範囲の外です
    public static let kanjiOutOfRange = "HK-MONEY-0004"

    /// 領収書の金額が扱える範囲の外です
    public static let receiptAmountOutOfRange = "HK-MONEY-0005"

    /// 表の欄が整数ではありません
    public static let cellNotInteger = "HK-MONEY-0006"
}
