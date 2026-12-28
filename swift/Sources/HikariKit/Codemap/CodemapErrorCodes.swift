// コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// コード変換表のエラー番号
public enum CodemapErrorCodes {
    /// default が指定されていません
    public static let missingDefault = "HK-CMAP-0001"

    /// 変換表の行が 2 列ありません
    public static let shortMapRow = "HK-CMAP-0002"

    /// 変換表にないコードです
    public static let codeNotFound = "HK-CMAP-0003"

    /// 同じコードに別のコードが対応しています
    public static let conflictingMapping = "HK-CMAP-0004"

    /// 空のコードがあります
    public static let blankCodeInMap = "HK-CMAP-0005"

    /// つなぐ相手がありません
    public static let unmatchedMiddle = "HK-CMAP-0006"

    /// コードの一覧が多すぎます
    public static let listTooLong = "HK-CMAP-0007"
}
