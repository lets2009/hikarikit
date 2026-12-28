package com.mileagetechno.hikarikit.runner;

import com.mileagetechno.hikarikit.ComErrorCodes;

/** 実行役自身が返すエラー（code は !INVALID など）。 */
final class Err extends RuntimeException {
    private static final long serialVersionUID = 1L;

    final String code;

    Err(String code, String message) {
        super(message);
        this.code = code;
    }

    /** 番号が表に無いとき。 */
    static Err badEnum(long code) {
        return new Err("!INVALID", "[" + ComErrorCodes.BAD_ENUM + "] 列挙の番号が不正です: " + code);
    }
}
