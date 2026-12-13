package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.bizcore.HikariKitError

/** bizcore（拡充の新しいモジュールの共通の部品）。関数は持たず、エラーの表記（!RANGE・!INVALID@場所など）の対応だけを登録する。 */
object BizcoreFns {
    @JvmStatic
    fun register(r: Reg) {
        r.addErrMapFirst { e -> if (e is HikariKitError) e.code() else null }
    }
}
