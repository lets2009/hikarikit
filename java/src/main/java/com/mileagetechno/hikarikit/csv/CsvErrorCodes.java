package com.mileagetechno.hikarikit.csv;

/** CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class CsvErrorCodes {
    private CsvErrorCodes() {
    }

    /** 引用符が閉じていません */
    public static final String UNCLOSED_QUOTE = "HK-CSV-0001";

    /** 閉じ引用符のあとに余計な文字があります */
    public static final String TEXT_AFTER_QUOTE = "HK-CSV-0002";

    /** 行が多すぎます */
    public static final String TOO_MANY_RECORDS = "HK-CSV-0003";

    /** 1 件ではありません */
    public static final String NOT_ONE_RECORD = "HK-CSV-0004";

    /** 1 行ではありません */
    public static final String NOT_ONE_ROW = "HK-CSV-0005";

    /** flags が 0〜3 の外です */
    public static final String BAD_FLAGS = "HK-CSV-0006";

    /** 項目の数が負です */
    public static final String NEGATIVE_COLUMN_COUNT = "HK-CSV-0007";

    /** 行・列が 1 より小さいです */
    public static final String ROW_COL_TOO_SMALL = "HK-CSV-0008";

    /** 列が XFD（16384 列目）を超えています */
    public static final String COLUMN_BEYOND_XFD = "HK-CSV-0009";

    /** 列名の書き方が不正です */
    public static final String BAD_COLUMN_NAME = "HK-CSV-0010";

    /** 列番号が 1 より小さいです */
    public static final String COLUMN_NUMBER_TOO_SMALL = "HK-CSV-0011";

    /** 行番号が不正です */
    public static final String BAD_ROW_NUMBER = "HK-CSV-0012";

    /** 行が 1048576 を超えています */
    public static final String ROW_BEYOND_LIMIT = "HK-CSV-0013";

    /** 範囲の書き方が不正です */
    public static final String BAD_RANGE = "HK-CSV-0014";
}
