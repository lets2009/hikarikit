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

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_LINE_QUOTE_FIELD = "input,delim=,mode=|HK-COM-0001=1.2";
    static final String LOOK_LINE_PARSE_RECORD = "text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0";
    static final String LOOK_LINE_FORMAT_RECORD = "fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0";
    static final String LOOK_SHEET_PARSE = "text,delim=,bom=|HK-COM-0001=1";
    static final String LOOK_SHEET_FORMAT = "table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4";
    static final String LOOK_SHEET_RECORD_COUNT = "text,delim=|HK-COM-0001=1 HK-CSV-0002=0";
    static final String LOOK_SHEET_COLUMN_COUNTS = "text,delim=|HK-COM-0001=1";
    static final String LOOK_SHEET_CHECK_COLUMNS = "text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2";
    static final String LOOK_SHEET_GET_CELL = "text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3";
    static final String LOOK_CELL_COLUMN_TO_NUMBER = "name|HK-CSV-0009=0 HK-CSV-0010=0";
    static final String LOOK_CELL_NUMBER_TO_COLUMN = "n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0";
    static final String LOOK_CELL_PARSE_REF = "ref|HK-CSV-0010=0 HK-CSV-0012=0";
    static final String LOOK_CELL_FORMAT_REF = "col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1";
    static final String LOOK_CELL_PARSE_RANGE = "range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0";
}
