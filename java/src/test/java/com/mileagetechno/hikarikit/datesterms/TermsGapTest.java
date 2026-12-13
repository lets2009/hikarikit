package com.mileagetechno.hikarikit.datesterms;

import static org.junit.jupiter.api.Assertions.assertThrows;

import org.junit.jupiter.api.Test;

class TermsGapTest {
    @Test
    void 月数がintに入らなければ範囲の外() {
        assertThrows(com.mileagetechno.hikarikit.datescalc.HikariKitCalcException.class, () -> TermsUtil.addMonthsOrd(100, 3000000000L, 0));
        assertThrows(com.mileagetechno.hikarikit.datescalc.HikariKitCalcException.class, () -> TermsUtil.addMonthsOrd(100, -3000000000L, 0));
    }
}
