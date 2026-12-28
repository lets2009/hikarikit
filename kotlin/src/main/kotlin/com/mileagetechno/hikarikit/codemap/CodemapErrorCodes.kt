package com.mileagetechno.hikarikit.codemap

/** コード変換表のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object CodemapErrorCodes {
    /** default が指定されていません */
    const val MISSING_DEFAULT = "HK-CMAP-0001"

    /** 変換表の行が 2 列ありません */
    const val SHORT_MAP_ROW = "HK-CMAP-0002"

    /** 変換表にないコードです */
    const val CODE_NOT_FOUND = "HK-CMAP-0003"

    /** 同じコードに別のコードが対応しています */
    const val CONFLICTING_MAPPING = "HK-CMAP-0004"

    /** 空のコードがあります */
    const val BLANK_CODE_IN_MAP = "HK-CMAP-0005"

    /** つなぐ相手がありません */
    const val UNMATCHED_MIDDLE = "HK-CMAP-0006"

    /** コードの一覧が多すぎます */
    const val LIST_TOO_LONG = "HK-CMAP-0007"
}
