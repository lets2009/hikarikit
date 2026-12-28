// 順位・ABC 分析のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 順位・ABC 分析のエラー番号
public enum RankingErrorCodes {
    /// 表の行の列が足りません
    public static let rowTooShort = "HK-RANK-0001"

    /// 上位の件数が負です
    public static let topNNegative = "HK-RANK-0002"

    /// 百分率の小数点以下が 2 桁を超えています
    public static let percentTooManyDecimals = "HK-RANK-0003"

    /// ABC 分析の境目が正しくありません
    public static let badAbcBoundary = "HK-RANK-0004"

    /// 金額が負です
    public static let negativeAmount = "HK-RANK-0005"

    /// 金額の合計が 0 です
    public static let totalZero = "HK-RANK-0006"

    /// ABC 分析の結果の形ではありません
    public static let badClassifyResult = "HK-RANK-0007"

    /// 累積構成比が正しくありません
    public static let badParetoPercent = "HK-RANK-0008"

    /// 上位の件数が多すぎます
    public static let topNTooLarge = "HK-RANK-0009"
}
