package com.mileagetechno.hikarikit.text;

/** 文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class TextErrorCodes {
    private TextErrorCodes() {
    }

    /** 全銀フォーマットで使えない文字です */
    public static final String CHAR_NOT_ZENGIN = "HK-TEXT-0001";

    /** 同じ種類の略語が 2 回あります */
    public static final String DUPLICATE_ABBREVIATION = "HK-TEXT-0002";

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_ZENGIN_TO_ZENGIN = "input,ext=|HK-TEXT-0001=0";
    static final String LOOK_ZENGIN_TO_ZENGIN_BYTES = "input,ext=|HK-TEXT-0001=0";
    static final String LOOK_ZENGIN_ACCOUNT_NAME = "input,ext=|HK-TEXT-0001=0 HK-TEXT-0002=0";
}
