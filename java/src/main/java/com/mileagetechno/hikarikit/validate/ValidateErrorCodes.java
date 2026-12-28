package com.mileagetechno.hikarikit.validate;

/** 入力の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class ValidateErrorCodes {
    private ValidateErrorCodes() {
    }

    /** マスクの指定が不正です */
    public static final String BAD_MASK = "HK-VALID-0001";

    /** DECIMAL の桁数の指定が不正です */
    public static final String BAD_DECIMAL_SPEC = "HK-VALID-0002";

    /** 文字の種類の指定が不正です */
    public static final String BAD_CHARSET_CLASSES = "HK-VALID-0003";

    /** 検査の種類がありません */
    public static final String UNKNOWN_RULE = "HK-VALID-0004";

    /** 検査の引数が不正です */
    public static final String BAD_RULE_PARAM = "HK-VALID-0005";

    /** 規則の行が多すぎます */
    public static final String TOO_MANY_RULES = "HK-VALID-0006";

    /** 規則の行の形が不正です */
    public static final String BAD_RULE_ROW = "HK-VALID-0007";

    /** キーの列の指定が不正です */
    public static final String BAD_KEY_COLUMNS = "HK-VALID-0008";

    /** キーの列の数が合いません */
    public static final String KEY_COLUMN_COUNT_MISMATCH = "HK-VALID-0009";

    /** 誤りの一覧の番号が数字ではありません */
    public static final String BAD_ERROR_LIST = "HK-VALID-0010";

    /** 合計の突き合わせの列の指定が不正です */
    public static final String BAD_SUM_COLUMN = "HK-VALID-0011";
}
