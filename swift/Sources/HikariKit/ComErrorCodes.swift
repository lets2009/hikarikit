// 共通のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 共通のエラー番号
public enum ComErrorCodes {
    /// 区分の番号が表にありません
    public static let badEnum = "HK-COM-0001"

    /// 存在しない日付です
    public static let noSuchDate = "HK-COM-0002"

    /// 64 ビットの最小値は使えません
    public static let int64Min = "HK-COM-0005"
}
