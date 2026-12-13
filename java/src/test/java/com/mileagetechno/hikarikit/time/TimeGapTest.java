package com.mileagetechno.hikarikit.time;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import org.junit.jupiter.api.Test;

class TimeGapTest {
    @Test
    void 分の書き方で大きすぎると範囲の外() {
        assertEquals(450, Duration.parse("450分"));
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class, () -> Duration.parse("9999999分")).getKind());
    }
}
