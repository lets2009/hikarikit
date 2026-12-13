package com.mileagetechno.hikarikit.runner;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;

/** bizcore（拡充の新しいモジュールの共通の部品）。関数は持たず、エラーの表記（!RANGE・!INVALID@場所など）の対応だけを登録する。 */
public final class BizcoreFns {
    private BizcoreFns() {
    }

    public static void register(Reg r) {
        r.addErrMapFirst(e -> e instanceof HikariKitError ? ((HikariKitError) e).code() : null);
    }
}
