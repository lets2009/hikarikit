// 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 10 進の形式（パック・ゾーン）のエラー番号
public enum DecimalFormatErrorCodes {
    /// 桁数が 1〜18 の外です
    public static let badDigitCount = "HK-DEC-0001"

    /// 値が桁数に入りません
    public static let digitsOverflow = "HK-DEC-0002"

    /// データが空です
    public static let emptyData = "HK-DEC-0003"

    /// 桁の部分が読めません
    public static let badDigitByte = "HK-DEC-0004"

    /// 符号が読めません
    public static let badSign = "HK-DEC-0005"

    /// バイト数が多すぎます
    public static let tooManyBytes = "HK-DEC-0006"

    /// 18 桁を超えます
    public static let valueTooManyDigits = "HK-DEC-0007"

    /// バイト数が桁数と合いません
    public static let byteLengthMismatch = "HK-DEC-0008"

    /// 値が PICTURE の桁数に収まりません
    public static let pictureOverflow = "HK-DEC-0009"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_PACKED_ENCODE = "value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
    static let LOOK_PACKED_DECODE = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
    static let LOOK_PACKED_IS_VALID = "data,style=,signed=|HK-COM-0001=1"
    static let LOOK_ZONED_ENCODE = "value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
    static let LOOK_ZONED_DECODE = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0"
    static let LOOK_ZONED_IS_VALID = "data,style=,signed=|HK-COM-0001=1"
    static let LOOK_BINARY_SIZE = "digits=,table=|HK-COM-0001=1 HK-DEC-0001=0"
    static let LOOK_BINARY_ENCODE = "value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0"
    static let LOOK_BINARY_DECODE = "data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0"
}
