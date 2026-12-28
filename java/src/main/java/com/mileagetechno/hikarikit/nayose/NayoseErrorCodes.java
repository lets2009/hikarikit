package com.mileagetechno.hikarikit.nayose;

/** 名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。 */
public final class NayoseErrorCodes {
    private NayoseErrorCodes() {
    }

    /** flags が 0〜255 の外です */
    public static final String BAD_FLAGS = "HK-NAYOSE-0001";
}
