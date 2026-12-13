package com.mileagetechno.hikarikit.money;

/** 範囲外の金額・不正な税率や端数処理の指定 */
public class HikariKitMoneyException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    public HikariKitMoneyException(String message) {
        super(message);
    }
}
