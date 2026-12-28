// 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字の検査のエラー番号
public enum TextCheckErrorCodes {
    /// flags の値が範囲の外です
    public static let badFlags = "HK-TCHK-0001"

    /// 1 文字ではありません
    public static let notOneChar = "HK-TCHK-0002"

    /// 水準が 1・2 以外です
    public static let badLevel = "HK-TCHK-0003"

    /// 郵便番号の形ではありません
    public static let badPostalFormat = "HK-TCHK-0004"
}
