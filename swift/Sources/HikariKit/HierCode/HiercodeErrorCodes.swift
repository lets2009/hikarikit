// 階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 階層コードのエラー番号
public enum HiercodeErrorCodes {
    /// 段の桁数の指定が不正です
    public static let badWidths = "HK-HCODE-0001"

    /// 区切り文字の指定が不正です
    public static let badSep = "HK-HCODE-0002"

    /// 使う文字の指定が不正です
    public static let badChars = "HK-HCODE-0003"

    /// コードが空です
    public static let codeEmpty = "HK-HCODE-0004"

    /// コードの長さが不正です
    public static let badCodeLength = "HK-HCODE-0005"

    /// 段の数が不正です
    public static let badLevelCount = "HK-HCODE-0006"

    /// 段の書き方が不正です
    public static let badSegment = "HK-HCODE-0007"

    /// 段が 0 です
    public static let zeroSegment = "HK-HCODE-0008"

    /// 段の数が多すぎます
    public static let tooManyLevels = "HK-HCODE-0009"

    /// 段の桁数に入りません
    public static let segmentOverflow = "HK-HCODE-0010"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_CODE_VALIDATE = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0003=1"
    static let LOOK_CODE_LEVEL = "code,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0 HK-HCODE-0007=0"
    static let LOOK_CODE_SEGMENTS = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0"
    static let LOOK_CODE_JOIN = "segments,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0006=0 HK-HCODE-0007=0"
    static let LOOK_CODE_PARENT = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0"
    static let LOOK_CODE_ANCESTORS = "code,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0 HK-HCODE-0008=0"
    static let LOOK_CODE_IS_ANCESTOR = "a,b,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-HCODE-0001=2 HK-HCODE-0004=0.1 HK-HCODE-0005=0.1.2 HK-HCODE-0006=1 HK-HCODE-0007=0.1"
    static let LOOK_CODE_SORT = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=1 HK-HCODE-0006=0 HK-HCODE-0007=0"
    static let LOOK_CODE_TO_TABLE = "codes,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-HCODE-0004=0 HK-HCODE-0005=0.1 HK-HCODE-0006=0 HK-HCODE-0007=0"
    static let LOOK_CODE_FROM_TABLE = "table,spec|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-BIZ-0019=1 HK-HCODE-0001=1 HK-TREE-0001=0 HK-TREE-0002=0"
    static let LOOK_CODE_NEXT_SIBLING = "codes,parent,spec,fill=|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-COM-0001=3 HK-HCODE-0001=2 HK-HCODE-0004=0 HK-HCODE-0005=2 HK-HCODE-0006=0.1 HK-HCODE-0007=0.1"
}
