// 比率・伸び率のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 比率・伸び率のエラー番号
public enum RatioErrorCodes {
    /// 負の値は使えません
    public static let negativeValue = "HK-RATIO-0001"

    /// 2 つの一覧の件数が違います
    public static let countMismatch = "HK-RATIO-0002"

    /// 表の行の列が足りません
    public static let rowTooShort = "HK-RATIO-0003"

    /// 期の書き方が正しくありません
    public static let badPeriodText = "HK-RATIO-0004"

    /// 期の月が 1〜12 の外です
    public static let badPeriodMonth = "HK-RATIO-0005"

    /// 期の書き方がそろっていません
    public static let periodStyleMixed = "HK-RATIO-0006"

    /// 同じ期が 2 回あります
    public static let duplicatePeriod = "HK-RATIO-0007"

    /// 遡る期数が 1〜1200 の外です
    public static let badLag = "HK-RATIO-0008"

    /// 移動平均の窓が 1〜100000 の外です
    public static let badWindow = "HK-RATIO-0009"

    /// 基準の位置が正しくありません
    public static let badBasePosition = "HK-RATIO-0010"

    /// 0000 年は扱えません
    public static let yearZero = "HK-RATIO-0011"
}
