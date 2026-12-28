package com.mileagetechno.hikarikit.date

import com.mileagetechno.hikarikit.ComErrorCodes

/** 休みの日を営業日に寄せる方法 */
enum class Adjust {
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

    companion object {
        /** C 版などの番号（0〜4）から。範囲外は INVALID */
        @JvmStatic
        fun ofCode(code: Int): Adjust {
            val all = values()
            if (code < 0 || code >= all.size) {
                throw HikariKitDateException(HikariKitDateException.Kind.INVALID, "寄せ方の番号が不正です: $code", ComErrorCodes.BAD_ENUM)
            }
            return all[code]
        }
    }
}
