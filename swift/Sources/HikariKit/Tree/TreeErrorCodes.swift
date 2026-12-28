// 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層（ツリー）のエラー番号
public enum TreeErrorCodes {
    /// 行の形が不正です
    public static let badRow = "HK-TREE-0001"

    /// id の重複か循環があります
    public static let dupOrCycle = "HK-TREE-0002"

    /// 表に無い id です
    public static let unknownId = "HK-TREE-0003"

    /// 番号が長すぎます
    public static let outlineTooLong = "HK-TREE-0004"
}
