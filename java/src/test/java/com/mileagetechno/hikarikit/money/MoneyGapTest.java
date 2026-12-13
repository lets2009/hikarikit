package com.mileagetechno.hikarikit.money;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class MoneyGapTest {
    @Test
    void 端数処理の番号() {
        for (Rounding r : Rounding.values()) {
            assertEquals(r, Rounding.ofCode(r.code()));
        }
    }
}
