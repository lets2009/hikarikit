package com.mileagetechno.hikarikit.number;

/** 検査用数字を計算できない入力（桁数違い・数字以外を含む など） */
public class HikariKitNumberException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    public HikariKitNumberException(String message) {
        super(message);
    }
}
