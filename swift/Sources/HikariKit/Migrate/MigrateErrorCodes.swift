// データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// データ移行の変換のエラー番号
public enum MigrateErrorCodes {
    /// 列番号の指定が不正です
    public static let badColumnList = "HK-MIG-0001"

    /// 表の行が多すぎます
    public static let tooManyRows = "HK-MIG-0002"

    /// 列番号が 1 未満です
    public static let badColumnNumber = "HK-MIG-0003"

    /// 列番号が大きすぎます
    public static let columnTooLarge = "HK-MIG-0004"

    /// 数として読めません
    public static let numberUnreadable = "HK-MIG-0005"

    /// 整数にできません
    public static let notWholeNumber = "HK-MIG-0006"

    /// 数の桁が多すぎます
    public static let numberTooLong = "HK-MIG-0007"

    /// 真偽として読めません
    public static let badBool = "HK-MIG-0008"

    /// CP932 で表せない文字があります
    public static let charNotCp932 = "HK-MIG-0009"

    /// 小数点以下の桁数が多すぎます
    public static let scaleTooLarge = "HK-MIG-0011"

    /// 合計が範囲の外です
    public static let sumOutOfRange = "HK-MIG-0012"

    /// 引数の指定が不正です
    public static let badArgument = "HK-MIG-0013"

    /// 指定の値が大きすぎます
    public static let valueTooLarge = "HK-MIG-0014"

    /// DECIMAL に収まりません
    public static let decimalOverflow = "HK-MIG-0015"

    /// 整数の型に収まりません
    public static let intOverflow = "HK-MIG-0016"

    /// 文字列が上限の長さを超えます
    public static let textTooLong = "HK-MIG-0017"

    /// 変換の引数が不正です
    public static let badParam = "HK-MIG-0018"

    /// concat は表の変換だけで使えます
    public static let concatNeedsTable = "HK-MIG-0019"

    /// 定義の行が多すぎます
    public static let tooManyRules = "HK-MIG-0020"

    /// 定義の表が空です
    public static let emptyDefs = "HK-MIG-0021"

    /// 定義の行の形が不正です
    public static let badDefRow = "HK-MIG-0022"

    /// 定義の元の列が不正です
    public static let badDefSource = "HK-MIG-0023"

    /// 桁あふれの定義の行が不正です
    public static let badLimitRow = "HK-MIG-0024"

    /// セルの値が読み取れません
    public static let cellUnreadable = "HK-MIG-0025"
}
