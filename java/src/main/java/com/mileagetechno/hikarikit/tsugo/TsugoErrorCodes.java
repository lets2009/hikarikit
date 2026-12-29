package com.mileagetechno.hikarikit.tsugo;

/** 突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class TsugoErrorCodes {
    private TsugoErrorCodes() {
    }

    /** spec の書き方が不正です */
    public static final String SPEC_SYNTAX = "HK-TSUGO-0001";

    /** spec の名前が不正です */
    public static final String BAD_SPEC_NAME = "HK-TSUGO-0002";

    /** spec に key がありません */
    public static final String MISSING_KEY = "HK-TSUGO-0003";

    /** key の列の組が不正です */
    public static final String BAD_KEY = "HK-TSUGO-0004";

    /** cmp の指定が不正です */
    public static final String BAD_CMP = "HK-TSUGO-0005";

    /** norm が 0〜255 の外です */
    public static final String BAD_NORM = "HK-TSUGO-0006";

    /** match が不正です */
    public static final String BAD_MATCH_MODE = "HK-TSUGO-0007";

    /** 列の番号が表の幅を超えています */
    public static final String COLUMN_BEYOND_WIDTH = "HK-TSUGO-0008";

    /** 状態が不正です */
    public static final String BAD_STATUS = "HK-TSUGO-0009";

    /** 組み合わせ探索の spec が不正です */
    public static final String BAD_FIND_SPEC = "HK-TSUGO-0010";

    /** max が 100 を超えています */
    public static final String MAX_TOO_LARGE = "HK-TSUGO-0011";

    /** 金額が範囲の外です */
    public static final String AMOUNT_OUT_OF_RANGE = "HK-TSUGO-0012";

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_MATCH_RECONCILE = "left,right,spec|HK-TSUGO-0001=2 HK-TSUGO-0002=2 HK-TSUGO-0004=2 HK-TSUGO-0005=2 HK-TSUGO-0007=2 HK-TSUGO-0008=0.1";
    static final String LOOK_MATCH_SUMMARY = "result|HK-TSUGO-0009=0";
    static final String LOOK_COMBINATION_FIND = "amounts,target,spec|HK-TSUGO-0001=2 HK-TSUGO-0010=2 HK-TSUGO-0012=0.1";
}
