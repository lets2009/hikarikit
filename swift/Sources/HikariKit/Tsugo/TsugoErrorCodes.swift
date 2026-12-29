// 突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 突合のエラー番号
public enum TsugoErrorCodes {
    /// spec の書き方が不正です
    public static let specSyntax = "HK-TSUGO-0001"

    /// spec の名前が不正です
    public static let badSpecName = "HK-TSUGO-0002"

    /// spec に key がありません
    public static let missingKey = "HK-TSUGO-0003"

    /// key の列の組が不正です
    public static let badKey = "HK-TSUGO-0004"

    /// cmp の指定が不正です
    public static let badCmp = "HK-TSUGO-0005"

    /// norm が 0〜255 の外です
    public static let badNorm = "HK-TSUGO-0006"

    /// match が不正です
    public static let badMatchMode = "HK-TSUGO-0007"

    /// 列の番号が表の幅を超えています
    public static let columnBeyondWidth = "HK-TSUGO-0008"

    /// 状態が不正です
    public static let badStatus = "HK-TSUGO-0009"

    /// 組み合わせ探索の spec が不正です
    public static let badFindSpec = "HK-TSUGO-0010"

    /// max が 100 を超えています
    public static let maxTooLarge = "HK-TSUGO-0011"

    /// 金額が範囲の外です
    public static let amountOutOfRange = "HK-TSUGO-0012"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_MATCH_RECONCILE = "left,right,spec|HK-TSUGO-0001=2 HK-TSUGO-0002=2 HK-TSUGO-0004=2 HK-TSUGO-0005=2 HK-TSUGO-0007=2 HK-TSUGO-0008=0.1"
    static let LOOK_MATCH_SUMMARY = "result|HK-TSUGO-0009=0"
    static let LOOK_COMBINATION_FIND = "amounts,target,spec|HK-TSUGO-0001=2 HK-TSUGO-0010=2 HK-TSUGO-0012=0.1"
}
