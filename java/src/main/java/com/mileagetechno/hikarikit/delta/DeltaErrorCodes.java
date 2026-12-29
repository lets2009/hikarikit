package com.mileagetechno.hikarikit.delta;

/** 差分の抽出のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class DeltaErrorCodes {
    private DeltaErrorCodes() {
    }

    /** 比べる列がキーの列と重なっています */
    public static final String COLS_OVERLAP_KEY = "HK-DELTA-0001";

    /** 同じキーの行があります */
    public static final String DUPLICATE_KEY = "HK-DELTA-0002";

    // エラーの文に足す引数の指定（内部用。ComErrorDetail.look に渡す。公開しない）
    static final String LOOK_DIFF_DIFF = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_ADDED = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_DELETED = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_CHANGED_ROWS = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_SUMMARY = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_CHANGED_COLUMNS = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
    static final String LOOK_DIFF_IS_SAME = "before,after,spec|HK-BIZ-0017=2 HK-BIZ-0018=2 HK-BIZ-0019=2 HK-DELTA-0002=0.1 HK-MIG-0001=2";
}
