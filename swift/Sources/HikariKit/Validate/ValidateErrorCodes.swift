// 入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 入力の検査のエラー番号
public enum ValidateErrorCodes {
    /// マスクの指定が不正です
    public static let badMask = "HK-VALID-0001"

    /// DECIMAL の桁数の指定が不正です
    public static let badDecimalSpec = "HK-VALID-0002"

    /// 文字の種類の指定が不正です
    public static let badCharsetClasses = "HK-VALID-0003"

    /// 検査の種類がありません
    public static let unknownRule = "HK-VALID-0004"

    /// 検査の引数が不正です
    public static let badRuleParam = "HK-VALID-0005"

    /// 規則の行が多すぎます
    public static let tooManyRules = "HK-VALID-0006"

    /// 規則の行の形が不正です
    public static let badRuleRow = "HK-VALID-0007"

    /// キーの列の指定が不正です
    public static let badKeyColumns = "HK-VALID-0008"

    /// キーの列の数が合いません
    public static let keyColumnCountMismatch = "HK-VALID-0009"

    /// 誤りの一覧の番号が数字ではありません
    public static let badErrorList = "HK-VALID-0010"

    /// 合計の突き合わせの列の指定が不正です
    public static let badSumColumn = "HK-VALID-0011"
}
