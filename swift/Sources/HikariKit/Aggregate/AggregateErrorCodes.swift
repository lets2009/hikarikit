// 期間・分類の集計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 期間・分類の集計のエラー番号
public enum AggregateErrorCodes {
    /// 表の行の列が足りません
    public static let rowTooShort = "HK-AGG-0001"

    /// 月度の名前の付け方と締め日が合いません
    public static let badNamingClosing = "HK-AGG-0002"

    /// 年齢階級の幅が 1〜100 の外です
    public static let badBandWidth = "HK-AGG-0003"

    /// 「何歳以上」とまとめる年齢が正しくありません
    public static let badOpenFrom = "HK-AGG-0004"

    /// 年齢が負です
    public static let ageNegative = "HK-AGG-0005"

    /// 基準日より後の生年月日があります
    public static let birthAfterBaseDate = "HK-AGG-0006"

    /// 階級の幅が 0 以下です
    public static let badClassWidth = "HK-AGG-0007"

    /// 集計方法が sum か count ではありません
    public static let badAgg = "HK-AGG-0008"

    /// 並び順が first か asc ではありません
    public static let badOrder = "HK-AGG-0009"

    /// 期間が長すぎます
    public static let periodTooLong = "HK-AGG-0010"

    /// 年齢が 200 を超えています
    public static let ageTooLarge = "HK-AGG-0011"

    /// 階級の数が多すぎます
    public static let tooManyClasses = "HK-AGG-0012"
}
