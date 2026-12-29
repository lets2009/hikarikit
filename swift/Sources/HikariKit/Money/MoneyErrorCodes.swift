// 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。

/// 金額のエラー番号
public enum MoneyErrorCodes {
    /// 金額が扱える範囲の外です
    public static let amountOutOfRange = "HK-MONEY-0001"

    /// 税率が 0〜100 の外です
    public static let rateOutOfRange = "HK-MONEY-0002"

    /// 割る数が 0 以下です
    public static let denominatorNotPositive = "HK-MONEY-0003"

    /// 漢数字・大字にできる範囲の外です
    public static let kanjiOutOfRange = "HK-MONEY-0004"

    /// 領収書の金額が扱える範囲の外です
    public static let receiptAmountOutOfRange = "HK-MONEY-0005"

    /// 表の欄が整数ではありません
    public static let cellNotInteger = "HK-MONEY-0006"

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.swift の lookAt に渡す。公開しない）
    static let LOOK_TAX_ROUND = "numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1"
    static let LOOK_TAX_TAX_OF_NET = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1"
    static let LOOK_TAX_GROSS_OF_NET = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1"
    static let LOOK_TAX_TAX_IN_GROSS = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1"
    static let LOOK_TAX_NET_OF_GROSS = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1"
    static let LOOK_TAX_INVOICE = "lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0"
    static let LOOK_KANJI_NUMBERS_TO_KANJI = "number|HK-MONEY-0004=0"
    static let LOOK_KANJI_NUMBERS_TO_DAIJI = "number|HK-MONEY-0004=0"
    static let LOOK_KANJI_NUMBERS_RECEIPT_AMOUNT = "number|HK-MONEY-0005=0"
    static let LOOK_KANJI_NUMBERS_WITH_COMMAS = "number|HK-COM-0005=0"
}
