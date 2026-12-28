package com.mileagetechno.hikarikit.migrate;

/** データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class MigrateErrorCodes {
    private MigrateErrorCodes() {
    }

    /** 列番号の指定が不正です */
    public static final String BAD_COLUMN_LIST = "HK-MIG-0001";

    /** 表の行が多すぎます */
    public static final String TOO_MANY_ROWS = "HK-MIG-0002";

    /** 列番号が 1 未満です */
    public static final String BAD_COLUMN_NUMBER = "HK-MIG-0003";

    /** 列番号が大きすぎます */
    public static final String COLUMN_TOO_LARGE = "HK-MIG-0004";

    /** 数として読めません */
    public static final String NUMBER_UNREADABLE = "HK-MIG-0005";

    /** 整数にできません */
    public static final String NOT_WHOLE_NUMBER = "HK-MIG-0006";

    /** 数の桁が多すぎます */
    public static final String NUMBER_TOO_LONG = "HK-MIG-0007";

    /** 真偽として読めません */
    public static final String BAD_BOOL = "HK-MIG-0008";

    /** CP932 で表せない文字があります */
    public static final String CHAR_NOT_CP932 = "HK-MIG-0009";

    /** 文字列に不正な文字が含まれています */
    public static final String SURROGATE_CHAR = "HK-MIG-0010";

    /** 小数点以下の桁数が多すぎます */
    public static final String SCALE_TOO_LARGE = "HK-MIG-0011";

    /** 合計が範囲の外です */
    public static final String SUM_OUT_OF_RANGE = "HK-MIG-0012";

    /** 引数の指定が不正です */
    public static final String BAD_ARGUMENT = "HK-MIG-0013";

    /** 指定の値が大きすぎます */
    public static final String VALUE_TOO_LARGE = "HK-MIG-0014";

    /** DECIMAL に収まりません */
    public static final String DECIMAL_OVERFLOW = "HK-MIG-0015";

    /** 整数の型に収まりません */
    public static final String INT_OVERFLOW = "HK-MIG-0016";

    /** 文字列が上限の長さを超えます */
    public static final String TEXT_TOO_LONG = "HK-MIG-0017";

    /** 変換の引数が不正です */
    public static final String BAD_PARAM = "HK-MIG-0018";

    /** concat は表の変換だけで使えます */
    public static final String CONCAT_NEEDS_TABLE = "HK-MIG-0019";

    /** 定義の行が多すぎます */
    public static final String TOO_MANY_RULES = "HK-MIG-0020";

    /** 定義の表が空です */
    public static final String EMPTY_DEFS = "HK-MIG-0021";

    /** 定義の行の形が不正です */
    public static final String BAD_DEF_ROW = "HK-MIG-0022";

    /** 定義の元の列が不正です */
    public static final String BAD_DEF_SOURCE = "HK-MIG-0023";

    /** 桁あふれの定義の行が不正です */
    public static final String BAD_LIMIT_ROW = "HK-MIG-0024";

    /** セルの値が読み取れません */
    public static final String CELL_UNREADABLE = "HK-MIG-0025";
}
