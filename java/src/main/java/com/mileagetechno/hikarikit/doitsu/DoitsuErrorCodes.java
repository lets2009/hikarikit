package com.mileagetechno.hikarikit.doitsu;

/** 同一判定のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DoitsuErrorCodes {
    private DoitsuErrorCodes() {
    }

    /** spec の書き方が不正です */
    public static final String SPEC_SYNTAX = "HK-DOITSU-0001";

    /** spec の名前が不正です */
    public static final String BAD_SPEC_NAME = "HK-DOITSU-0002";

    /** spec に fields がありません */
    public static final String MISSING_FIELDS = "HK-DOITSU-0003";

    /** fields の書き方が不正です */
    public static final String BAD_FIELDS = "HK-DOITSU-0004";

    /** fields が多すぎます */
    public static final String TOO_MANY_FIELDS = "HK-DOITSU-0005";

    /** threshold が 1〜100 の外です */
    public static final String BAD_THRESHOLD = "HK-DOITSU-0006";

    /** block の書き方が不正です */
    public static final String BAD_BLOCK = "HK-DOITSU-0007";

    /** block が多すぎます */
    public static final String TOO_MANY_BLOCKS = "HK-DOITSU-0008";

    /** max_pairs が 1〜10000000 の外です */
    public static final String BAD_MAX_PAIRS = "HK-DOITSU-0009";

    /** 比べる組の数が上限を超えています */
    public static final String TOO_MANY_PAIRS = "HK-DOITSU-0010";

    /** 列の番号が表の幅を超えています */
    public static final String COLUMN_BEYOND_WIDTH = "HK-DOITSU-0011";
}
