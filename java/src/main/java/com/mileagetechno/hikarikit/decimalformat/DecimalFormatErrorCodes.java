package com.mileagetechno.hikarikit.decimalformat;

/** 10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DecimalFormatErrorCodes {
    private DecimalFormatErrorCodes() {
    }

    /** 桁数が 1〜18 の外です */
    public static final String BAD_DIGIT_COUNT = "HK-DEC-0001";

    /** 値が桁数に入りません */
    public static final String DIGITS_OVERFLOW = "HK-DEC-0002";

    /** データが空です */
    public static final String EMPTY_DATA = "HK-DEC-0003";

    /** 桁の部分が読めません */
    public static final String BAD_DIGIT_BYTE = "HK-DEC-0004";

    /** 符号が読めません */
    public static final String BAD_SIGN = "HK-DEC-0005";

    /** バイト数が多すぎます */
    public static final String TOO_MANY_BYTES = "HK-DEC-0006";

    /** 18 桁を超えます */
    public static final String VALUE_TOO_MANY_DIGITS = "HK-DEC-0007";

    /** バイト数が桁数と合いません */
    public static final String BYTE_LENGTH_MISMATCH = "HK-DEC-0008";

    /** 値が PICTURE の桁数に収まりません */
    public static final String PICTURE_OVERFLOW = "HK-DEC-0009";
}
