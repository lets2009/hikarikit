// 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 文字のエラー番号
public enum TextErrorCodes {
    /// 全銀フォーマットで使えない文字です
    public static let charNotZengin = "HK-TEXT-0001"

    /// 同じ種類の略語が 2 回あります
    public static let duplicateAbbreviation = "HK-TEXT-0002"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_ZENGIN_TO_ZENGIN = "input,ext=|HK-TEXT-0001=0"
    static let LOOK_ZENGIN_TO_ZENGIN_BYTES = "input,ext=|HK-TEXT-0001=0"
    static let LOOK_ZENGIN_ACCOUNT_NAME = "input,ext=|HK-TEXT-0001=0 HK-TEXT-0002=0"
}
