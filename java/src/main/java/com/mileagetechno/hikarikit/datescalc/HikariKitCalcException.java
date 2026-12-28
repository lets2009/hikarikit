package com.mileagetechno.hikarikit.datescalc;

import com.mileagetechno.hikarikit.date.HikariKitDateException;

/**
 * 日付の拡充（dates_calc・dates_text・dates_calendar・koyomi）の例外。
 * 日付モジュールの {@link HikariKitDateException} の子で、{@code getKind()} が RANGE・INVALID・PARSE を表す。
 * 拡充の各モジュールは、日付モジュールを直接使わず、この例外を通して使う。
 */
public class HikariKitCalcException extends HikariKitDateException {
    private static final long serialVersionUID = 1L;

    public HikariKitCalcException(Kind kind, String message) {
        super(kind, message);
    }

    /** エラー番号つき。番号は文面の先頭にも付く */
    public HikariKitCalcException(Kind kind, String errorCode, String message) {
        super(kind, errorCode, message);
    }
}
