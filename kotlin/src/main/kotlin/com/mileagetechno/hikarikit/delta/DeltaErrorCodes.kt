package com.mileagetechno.hikarikit.delta

/** 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
object DeltaErrorCodes {
    /** 比べる列がキーの列と重なっています */
    const val COLS_OVERLAP_KEY = "HK-DELTA-0001"

    /** 同じキーの行があります */
    const val DUPLICATE_KEY = "HK-DELTA-0002"
}
