package com.mileagetechno.hikarikit.reconciletotals;

/** 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class ReconcileTotalsErrorCodes {
    private ReconcileTotalsErrorCodes() {
    }

    /** 空のセルがあります */
    public static final String BLANK_NUMBER = "HK-RECON-0001";

    /** コントロールトータルの指定が不正です */
    public static final String BAD_CONTROL_SPEC = "HK-RECON-0002";

    /** 行の列数が多すぎます */
    public static final String ROW_TOO_WIDE = "HK-RECON-0003";

    /** コントロールトータルの列が数字ではありません */
    public static final String BAD_TOTAL_COLUMN = "HK-RECON-0004";

    /** 区間の行数が 1 未満です */
    public static final String BAD_BLOCK_SIZE = "HK-RECON-0005";

    /** 区間の行数が多すぎます */
    public static final String BLOCK_SIZE_TOO_LARGE = "HK-RECON-0006";
}
