// 固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 固定長のエラー番号
public enum FixedErrorCodes {
    /// CP932 に無い文字があります
    public static let charNotInCp932 = "HK-FIXED-0001"

    /// 幅が小さすぎます
    public static let badWidth = "HK-FIXED-0002"

    /// 幅が大きすぎます
    public static let widthTooLarge = "HK-FIXED-0003"

    /// 埋め文字が 1 文字ではありません
    public static let badFillLength = "HK-FIXED-0004"

    /// 埋め文字が CP932 に無い文字です
    public static let fillNotInCp932 = "HK-FIXED-0005"

    /// 値が幅・項目の長さを超えています
    public static let valueTooLong = "HK-FIXED-0006"

    /// 数の桁があふれます
    public static let digitsOverflow = "HK-FIXED-0007"

    /// 負の数は書けません
    public static let negativeNotAllowed = "HK-FIXED-0008"

    /// 項目の定義が空です
    public static let specEmpty = "HK-FIXED-0009"

    /// 項目が多すぎます
    public static let tooManyFields = "HK-FIXED-0010"

    /// 項目の定義が不正です
    public static let badFieldDefinition = "HK-FIXED-0011"

    /// レコードが長すぎます
    public static let recordTooLong = "HK-FIXED-0012"

    /// CP932 として読めません
    public static let badCp932Bytes = "HK-FIXED-0013"

    /// 項目の中身が種類と合いません
    public static let fieldKindMismatch = "HK-FIXED-0014"

    /// 数字の項目が数字ではありません
    public static let notANumber = "HK-FIXED-0015"

    /// レコードの長さが定義と違います
    public static let recordLengthMismatch = "HK-FIXED-0016"

    /// 値が項目の種類に合いません
    public static let valueKindMismatch = "HK-FIXED-0017"

    /// 数字の項目の値が数字ではありません
    public static let valueNotANumber = "HK-FIXED-0018"

    /// 項目の名前が定義と合いません
    public static let fieldNameMismatch = "HK-FIXED-0019"
}
