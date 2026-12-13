package com.mileagetechno.hikarikit.datescalc;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class DatesCalcGapTest {
    @Test
    void 年を足す_2月29日は28日に() {
        assertEquals(LocalDate.of(2025, 2, 28), DateCalc.addYears(LocalDate.of(2024, 2, 29), 1));
    }

    @Test
    void 日付はnullを受けない() {
        assertThrows(NullPointerException.class, () -> DateCore.ordOf(null));
    }

    @Test
    void 数字だけの文字列() {
        assertFalse(DateCore.isDig(""));
        assertTrue(DateCore.isDig("0123"));
        assertFalse(DateCore.isDig("12a"));
        assertEquals(Integer.MAX_VALUE, DateCore.digVal("1234567890"));
        assertEquals(123456789, DateCore.digVal("123456789"));
    }
}
