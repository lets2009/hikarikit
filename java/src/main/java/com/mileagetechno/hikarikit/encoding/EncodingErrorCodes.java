package com.mileagetechno.hikarikit.encoding;

/** 文字コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class EncodingErrorCodes {
    private EncodingErrorCodes() {
    }

    /** 置き換え表の書き方が不正です */
    public static final String BAD_REPLACE_TABLE = "HK-ENC-0001";

    /** 表の項目が多すぎます */
    public static final String TABLE_TOO_LARGE = "HK-ENC-0002";

    /** UTF-8 として読めないバイトがあります */
    public static final String BAD_UTF8 = "HK-ENC-0003";

    /** UTF-16 として読めないバイトがあります */
    public static final String BAD_UTF16 = "HK-ENC-0004";

    /** 先頭に BOM がありません */
    public static final String NO_BOM = "HK-ENC-0005";

    /** 変換できない文字があります */
    public static final String CHAR_NOT_CONVERTIBLE = "HK-ENC-0006";

    /** 読めないバイトがあります */
    public static final String BAD_BYTES = "HK-ENC-0007";

    /** 変換表の書き方が不正です */
    public static final String BAD_CONVERSION_TABLE = "HK-ENC-0008";
}
