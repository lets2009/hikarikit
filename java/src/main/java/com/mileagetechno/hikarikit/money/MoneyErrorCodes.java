package com.mileagetechno.hikarikit.money;

/** 金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class MoneyErrorCodes {
    private MoneyErrorCodes() {
    }

    /** 金額が扱える範囲の外です */
    public static final String AMOUNT_OUT_OF_RANGE = "HK-MONEY-0001";

    /** 税率が 0〜100 の外です */
    public static final String RATE_OUT_OF_RANGE = "HK-MONEY-0002";

    /** 割る数が 0 以下です */
    public static final String DENOMINATOR_NOT_POSITIVE = "HK-MONEY-0003";

    /** 漢数字・大字にできる範囲の外です */
    public static final String KANJI_OUT_OF_RANGE = "HK-MONEY-0004";

    /** 領収書の金額が扱える範囲の外です */
    public static final String RECEIPT_AMOUNT_OUT_OF_RANGE = "HK-MONEY-0005";

    /** 表の欄が整数ではありません */
    public static final String CELL_NOT_INTEGER = "HK-MONEY-0006";
}
