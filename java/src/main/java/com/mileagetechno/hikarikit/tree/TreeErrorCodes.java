package com.mileagetechno.hikarikit.tree;

/** 階層（ツリー）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class TreeErrorCodes {
    private TreeErrorCodes() {
    }

    /** 行の形が不正です */
    public static final String BAD_ROW = "HK-TREE-0001";

    /** id の重複か循環があります */
    public static final String DUP_OR_CYCLE = "HK-TREE-0002";

    /** 表に無い id です */
    public static final String UNKNOWN_ID = "HK-TREE-0003";

    /** 番号が長すぎます */
    public static final String OUTLINE_TOO_LONG = "HK-TREE-0004";
}
