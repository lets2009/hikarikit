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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_PERIOD_PERIOD_OF = "date,unit=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_PERIOD_LIST_PERIODS = "from,to,unit=,spec|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-BIZ-0019=3 HK-CALC-0001=0.1 HK-COM-0001=2 HK-COM-0002=0.1"
    static let LOOK_PERIOD_BY_PERIOD = "table,unit=,spec|HK-AGG-0001=0 HK-BIZ-0005=2 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-CALC-0001=0 HK-COM-0001=1 HK-COM-0002=0"
    static let LOOK_AGE_AGE_BAND = "age,width=,open_from=|HK-AGG-0003=1 HK-AGG-0004=2 HK-AGG-0005=0 HK-AGG-0011=0"
    static let LOOK_AGE_BY_AGE_BAND = "births,asof,width=,open_from=|HK-AGG-0003=2 HK-AGG-0004=3 HK-CALC-0001=0.1 HK-COM-0002=0.1"
    static let LOOK_HISTOGRAM_BINS = "values,spec|HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0012=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1"
    static let LOOK_HISTOGRAM_CLASS_OF = "value,width,start,right=|HK-AGG-0007=1 HK-BIZ-0008=0.1.2 HK-BIZ-0011=0.1.2 HK-COM-0001=3"
    static let LOOK_CROSS_CROSSTAB = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1"
    static let LOOK_GROUP_GROUP_BY = "table,spec|HK-AGG-0001=0 HK-AGG-0009=1 HK-BIZ-0005=1 HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1"
}
