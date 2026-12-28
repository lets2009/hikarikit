// 統計のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 統計のエラー番号
public enum StatsErrorCodes {
    /// 分位の位置が正しくありません
    public static let badQuantilePosition = "HK-STATS-0001"

    /// 2 つの一覧の件数が違います
    public static let countMismatch = "HK-STATS-0002"

    /// 重みが負です
    public static let negativeWeight = "HK-STATS-0003"
}
