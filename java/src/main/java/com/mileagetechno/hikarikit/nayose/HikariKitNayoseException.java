package com.mileagetechno.hikarikit.nayose;

/** JP Hikari Kit 名寄せモジュールの例外。flags・corp_mode が範囲外のときに投げる。 */
public class HikariKitNayoseException extends IllegalArgumentException {
    private static final long serialVersionUID = 1L;

    public HikariKitNayoseException(String message) {
        super(message);
    }
}
