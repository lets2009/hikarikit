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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_VALUE_IS_DECIMAL = "text,precision=,scale=|HK-VALID-0002=1.2"
    static let LOOK_VALUE_IS_DATE = "text,mode=|HK-COM-0001=1"
    static let LOOK_VALUE_IS_TIME = "text,mode=|HK-COM-0001=1"
    static let LOOK_VALUE_IS_POSTAL = "text,mode=|HK-COM-0001=1"
    static let LOOK_VALUE_IS_EMAIL = "text,mode=|HK-COM-0001=1"
    static let LOOK_VALUE_IS_CHARSET = "text,classes=|HK-VALID-0003=1"
    static let LOOK_VALUE_MATCHES_MASK = "text,mask|HK-VALID-0001=1"
    static let LOOK_VALUE_COMPARE_DECIMAL = "a,b|HK-MIG-0005=0.1 HK-MIG-0007=0.1"
    static let LOOK_RULE_CHECK_VALUE = "text,kind,params|HK-MIG-0005=2 HK-MIG-0007=2 HK-VALID-0004=1 HK-VALID-0005=2"
    static let LOOK_RULE_CHECK_RULES = "rules|HK-VALID-0004=0 HK-VALID-0005=0 HK-VALID-0007=0"
    static let LOOK_TABLE_CHECK = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0004=1 HK-VALID-0005=1 HK-VALID-0007=1"
    static let LOOK_TABLE_SUMMARY = "errors|HK-VALID-0010=0"
    static let LOOK_TABLE_FIND_DUPLICATES = "table,keys,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0008=1"
    static let LOOK_TABLE_CHECK_REF = "table,cols,ref,refcols,options|HK-BIZ-0005=4 HK-BIZ-0017=4 HK-BIZ-0018=4 HK-VALID-0008=1.3"
    static let LOOK_TABLE_CHECK_ROWS = "table,rules,options|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-VALID-0007=1"
    static let LOOK_TABLE_CHECK_SUM = "detail,totals,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-VALID-0011=2"
}
