package com.mileagetechno.hikarikit.reconciletotals

/** 移行の照合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object ReconcileTotalsErrorCodes {
    /** 空のセルがあります */
    const val BLANK_NUMBER = "HK-RECON-0001"

    /** コントロールトータルの指定が不正です */
    const val BAD_CONTROL_SPEC = "HK-RECON-0002"

    /** 行の列数が多すぎます */
    const val ROW_TOO_WIDE = "HK-RECON-0003"

    /** コントロールトータルの列が数字ではありません */
    const val BAD_TOTAL_COLUMN = "HK-RECON-0004"

    /** 区間の行数が 1 未満です */
    const val BAD_BLOCK_SIZE = "HK-RECON-0005"

    /** 区間の行数が多すぎます */
    const val BLOCK_SIZE_TOO_LARGE = "HK-RECON-0006"
}
