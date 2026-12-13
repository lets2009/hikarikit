package com.mileagetechno.hikarikit.tsugo;

/** JP Hikari Kit 突合モジュールの例外。spec が不正・列が範囲外・金額が範囲外のときに投げる。 */
public class HikariKitTsugoException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    public HikariKitTsugoException(String message) {
        super(message);
    }
}
