// 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 同一判定のエラー番号
public enum DoitsuErrorCodes {
    /// spec の書き方が不正です
    public static let specSyntax = "HK-DOITSU-0001"

    /// spec の名前が不正です
    public static let badSpecName = "HK-DOITSU-0002"

    /// spec に fields がありません
    public static let missingFields = "HK-DOITSU-0003"

    /// fields の書き方が不正です
    public static let badFields = "HK-DOITSU-0004"

    /// fields が多すぎます
    public static let tooManyFields = "HK-DOITSU-0005"

    /// threshold が 1〜100 の外です
    public static let badThreshold = "HK-DOITSU-0006"

    /// block の書き方が不正です
    public static let badBlock = "HK-DOITSU-0007"

    /// block が多すぎます
    public static let tooManyBlocks = "HK-DOITSU-0008"

    /// max_pairs が 1〜10000000 の外です
    public static let badMaxPairs = "HK-DOITSU-0009"

    /// 比べる組の数が上限を超えています
    public static let tooManyPairs = "HK-DOITSU-0010"

    /// 列の番号が表の幅を超えています
    public static let columnBeyondWidth = "HK-DOITSU-0011"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_SCORE_PAIR = "a,b,spec|HK-DOITSU-0001=2 HK-DOITSU-0002=2 HK-DOITSU-0004=2"
    static let LOOK_CLUSTER_GROUP = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0"
    static let LOOK_CLUSTER_PAIRS = "rows,spec|HK-DOITSU-0001=1 HK-DOITSU-0002=1 HK-DOITSU-0004=1 HK-DOITSU-0007=1 HK-DOITSU-0011=0"
}
