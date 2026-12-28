package com.mileagetechno.hikarikit.number;

/** 番号のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class NumberErrorCodes {
    private NumberErrorCodes() {
    }

    /** 検査用数字の元の桁が不正です */
    public static final String BAD_DIGITS = "HK-NUM-0001";

    /** GTIN の桁数が不正です */
    public static final String BAD_GTIN_LENGTH = "HK-NUM-0002";

    /** 公的コードの元の桁が不正です */
    public static final String BAD_PUBLIC_CODE_BODY = "HK-NUM-0003";

    /** 電話番号として整形できません */
    public static final String CANNOT_FORMAT_PHONE = "HK-NUM-0004";

    /** 郵便番号として整形できません */
    public static final String CANNOT_FORMAT_POSTAL = "HK-NUM-0005";
}
