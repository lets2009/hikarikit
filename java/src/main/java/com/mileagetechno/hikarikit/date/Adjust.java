package com.mileagetechno.hikarikit.date;

import com.mileagetechno.hikarikit.ComErrorCodes;


/** 休みの日を営業日に寄せる方法 */
public enum Adjust {
    /** 寄せない */
    NONE,
    /** 翌営業日 */
    FOLLOWING,
    /** 前営業日 */
    PRECEDING,
    /** 翌営業日。ただし月をまたぐなら前営業日 */
    MODIFIED_FOLLOWING,
    /** 前営業日。ただし月をまたぐなら翌営業日 */
    MODIFIED_PRECEDING;

    /** C 版などの番号（0〜4）から */
    public static Adjust ofCode(int code) {
        if (code < 0 || code >= values().length) {
            throw new HikariKitDateException(HikariKitDateException.Kind.INVALID, ComErrorCodes.BAD_ENUM, "寄せ方の番号が不正です: " + code);
        }
        return values()[code];
    }
}
