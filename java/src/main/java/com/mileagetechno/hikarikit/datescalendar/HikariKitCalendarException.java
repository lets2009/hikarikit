package com.mileagetechno.hikarikit.datescalendar;

import com.mileagetechno.hikarikit.datescalc.HikariKitCalcException;

/**
 * カレンダーの定義の誤り。{@link #getWhere()} に場所（{@code yearly:2} や {@code weekly} など）が入る（無ければ null）。
 * kind は INVALID。実行役の取り決めでは {@code !INVALID@yearly:2} と書く。
 */
public final class HikariKitCalendarException extends HikariKitCalcException {
    private static final long serialVersionUID = 1L;

    private final String where;

    HikariKitCalendarException(String errorCode, String message, String where) {
        super(Kind.INVALID, errorCode, message);
        this.where = where;
    }

    /** 誤りの場所（名前か 名前:何番目）。無ければ null（空文字と区別する） */
    public String getWhere() {
        return where;
    }
}
