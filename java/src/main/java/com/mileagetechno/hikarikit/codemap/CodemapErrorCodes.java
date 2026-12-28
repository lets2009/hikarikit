package com.mileagetechno.hikarikit.codemap;

/** コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class CodemapErrorCodes {
    private CodemapErrorCodes() {
    }

    /** default が指定されていません */
    public static final String MISSING_DEFAULT = "HK-CMAP-0001";

    /** 変換表の行が 2 列ありません */
    public static final String SHORT_MAP_ROW = "HK-CMAP-0002";

    /** 変換表にないコードです */
    public static final String CODE_NOT_FOUND = "HK-CMAP-0003";

    /** 同じコードに別のコードが対応しています */
    public static final String CONFLICTING_MAPPING = "HK-CMAP-0004";

    /** 空のコードがあります */
    public static final String BLANK_CODE_IN_MAP = "HK-CMAP-0005";

    /** つなぐ相手がありません */
    public static final String UNMATCHED_MIDDLE = "HK-CMAP-0006";

    /** コードの一覧が多すぎます */
    public static final String LIST_TOO_LONG = "HK-CMAP-0007";
}
