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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_MAP_NORMALIZE_KEY = "code,fold=|HK-COM-0001=1"
    static let LOOK_MAP_APPLY = "code,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=0.1.2"
    static let LOOK_MAP_APPLY_ALL = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1 HK-CMAP-0003=2 HK-CMAP-0004=1"
    static let LOOK_MAP_APPLY_COLUMN = "table,col=,map,options|HK-BIZ-0005=3 HK-BIZ-0017=3 HK-BIZ-0018=3 HK-CMAP-0002=2 HK-CMAP-0003=3 HK-MIG-0003=1 HK-MIG-0004=1"
    static let LOOK_MAP_CHECK = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
    static let LOOK_MAP_FIND_CYCLES = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
    static let LOOK_MAP_MANY_TO_ONE = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
    static let LOOK_MAP_ONE_TO_MANY = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0"
    static let LOOK_MAP_INVERT = "map,options|HK-BIZ-0005=1 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-CMAP-0002=0 HK-CMAP-0005=0"
    static let LOOK_MAP_UNMAPPED = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1"
    static let LOOK_MAP_UNUSED = "codes,map,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=1"
    static let LOOK_MAP_COMPOSE = "a,b,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-CMAP-0002=0.1 HK-CMAP-0006=0"
}
