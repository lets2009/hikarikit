package com.mileagetechno.hikarikit.aggregate;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import org.junit.jupiter.api.Test;

/** 分岐の網羅（第 3 段）：実行役からは作れない入力（null）。 */
class AggregateG2Test {
    @Test
    void 日付が_null_なら誤り() {
        assertThrows(HikariKitError.class, () -> AggUtil.pdate(null));
    }
}
