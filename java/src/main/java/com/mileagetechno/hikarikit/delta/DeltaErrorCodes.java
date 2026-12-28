package com.mileagetechno.hikarikit.delta;

/** 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DeltaErrorCodes {
    private DeltaErrorCodes() {
    }

    /** 比べる列がキーの列と重なっています */
    public static final String COLS_OVERLAP_KEY = "HK-DELTA-0001";

    /** 同じキーの行があります */
    public static final String DUPLICATE_KEY = "HK-DELTA-0002";
}
