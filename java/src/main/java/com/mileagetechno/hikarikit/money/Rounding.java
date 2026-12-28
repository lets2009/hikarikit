package com.mileagetechno.hikarikit.money;

import com.mileagetechno.hikarikit.ComErrorCodes;

/** 端数処理の方法。数値（code）は C 版・COBOL 版などと同じ */
public enum Rounding {
    /** 切り捨て（0 に近いほうへ。-1.5 → -1） */
    DOWN,
    /** 四捨五入（0.5 は 0 から遠いほうへ。-1.5 → -2） */
    HALF_UP,
    /** 切り上げ（0 から遠いほうへ。-1.2 → -2） */
    UP,
    /** 銀行型の丸め（0.5 は偶数のほうへ。2.5 → 2、3.5 → 4） */
    HALF_EVEN;

    public int code() {
        return ordinal();
    }

    public static Rounding ofCode(int code) {
        if (code < 0 || code >= values().length) {
            throw new HikariKitMoneyException(ComErrorCodes.BAD_ENUM, "端数処理の番号が不正です: " + code);
        }
        return values()[code];
    }
}
