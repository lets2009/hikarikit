package com.mileagetechno.hikarikit.doitsu;

/** JP Hikari Kit 同一判定モジュールの例外。spec が不正・列が表の幅を超える・比べる組の数が max_pairs を超えるときに投げる。 */
public class HikariKitDoitsuException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    public HikariKitDoitsuException(String message) {
        super(message);
    }
}
