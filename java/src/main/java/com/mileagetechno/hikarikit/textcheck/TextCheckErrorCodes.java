package com.mileagetechno.hikarikit.textcheck;

/** 文字の検査のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class TextCheckErrorCodes {
    private TextCheckErrorCodes() {
    }

    /** flags の値が範囲の外です */
    public static final String BAD_FLAGS = "HK-TCHK-0001";

    /** 1 文字ではありません */
    public static final String NOT_ONE_CHAR = "HK-TCHK-0002";

    /** 水準が 1・2 以外です */
    public static final String BAD_LEVEL = "HK-TCHK-0003";

    /** 郵便番号の形ではありません */
    public static final String BAD_POSTAL_FORMAT = "HK-TCHK-0004";

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_KIND_IS_ZENKAKU_KANA = "input,flags=|HK-TCHK-0001=1";
    static final String LOOK_KIND_IS_HANKAKU_KANA = "input,flags=|HK-TCHK-0001=1";
    static final String LOOK_KIND_IS_HIRAGANA = "input,flags=|HK-TCHK-0001=1";
    static final String LOOK_KIND_IS_ALNUM = "input,width=|HK-COM-0001=1";
    static final String LOOK_KIND_IS_DIGITS = "input,width=|HK-COM-0001=1";
    static final String LOOK_KIND_JIS_LEVEL = "char|HK-TCHK-0002=0";
    static final String LOOK_KIND_IS_JIS_X0208 = "input,max_level=,single_byte=|HK-TCHK-0003=1";
    static final String LOOK_KIND_FIND_CONTROL = "input,flags=|HK-TCHK-0001=1";
    static final String LOOK_KIND_IS_POSTAL_CODE = "input,style=|HK-COM-0001=1";
    static final String LOOK_KIND_FORMAT_POSTAL_CODE = "input,hyphen=|HK-TCHK-0004=0";
    static final String LOOK_KIND_IS_KANA_NAME = "input,kind=,sep=|HK-COM-0001=1.2";
    static final String LOOK_CLEAN_TRIM = "input,scope=,mode=|HK-COM-0001=1.2";
    static final String LOOK_CLEAN_SQUEEZE_SPACES = "input,scope=,keep=|HK-COM-0001=1.2";
    static final String LOOK_CLEAN_NORMALIZE_NEWLINE = "input,style=|HK-COM-0001=1";
    static final String LOOK_CLEAN_REMOVE_CONTROL = "input,flags=|HK-TCHK-0001=1";
}
