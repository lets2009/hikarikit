// 数の書き方のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 数の書き方のエラー番号
public enum NumtextErrorCodes {
    /// 文字列が長すぎます
    public static let textTooLong = "HK-NTEXT-0001"

    /// 「¥」と「円」が両方あります
    public static let currencyMarkConflict = "HK-NTEXT-0002"

    /// 符号が 2 つ以上あります
    public static let tooManySigns = "HK-NTEXT-0003"

    /// 数字として読めません
    public static let notANumber = "HK-NTEXT-0004"

    /// 単位の順序が不正です
    public static let badUnitOrder = "HK-NTEXT-0005"

    /// 桁数が多すぎます
    public static let tooManyDigits = "HK-NTEXT-0006"

    /// 値が扱える範囲の外です
    public static let valueOutOfRange = "HK-NTEXT-0007"

    /// 小数点以下の桁数が 0〜18 の外です
    public static let scaleOutOfRange = "HK-NTEXT-0008"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_PARSE_AMOUNT = "text,rounding=|HK-COM-0001=1 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0"
    static let LOOK_PARSE_FIXED = "text,scale=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2 HK-NTEXT-0001=0 HK-NTEXT-0004=0 HK-NTEXT-0006=0"
    static let LOOK_KANJI_PARSE = "text|HK-NTEXT-0001=0 HK-NTEXT-0004=0"
    static let LOOK_KANJI_TO_POSITIONAL = "number|HK-COM-0005=0 HK-NTEXT-0007=0"
    static let LOOK_FORMAT_FIXED = "value,scale=,comma=|HK-COM-0005=0 HK-NTEXT-0008=1"
    static let LOOK_FORMAT_NEGATIVE = "amount,style=|HK-COM-0001=1 HK-COM-0005=0"
    static let LOOK_FORMAT_MAN_OKU = "amount,style=|HK-COM-0001=1 HK-COM-0005=0 HK-NTEXT-0007=0"
    static let LOOK_FORMAT_TO_UNIT = "amount,unit=,scale=,rounding=|HK-BIZ-0016=2 HK-COM-0001=1.3 HK-COM-0005=0 HK-NTEXT-0007=0"
    static let LOOK_FORMAT_FROM_UNIT = "value,scale=,unit=,rounding=|HK-BIZ-0016=1 HK-COM-0001=2.3 HK-COM-0005=0 HK-NTEXT-0007=0"
    static let LOOK_FIXED_RESCALE = "value,from_scale=,to_scale=,rounding=|HK-COM-0001=3 HK-COM-0005=0 HK-NTEXT-0007=0 HK-NTEXT-0008=1.2"
}
