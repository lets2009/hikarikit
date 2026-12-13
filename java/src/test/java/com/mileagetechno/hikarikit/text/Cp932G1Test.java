package com.mileagetechno.hikarikit.text;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import org.junit.jupiter.api.Test;

/** コードポイントの負の値は文字列からは作れないので、直接渡して確かめる。 */
class Cp932G1Test {
    @Test
    void 負のコードポイントは表せない() {
        assertFalse(Cp932.isCp932Char(-1));
        assertFalse(Cp932.isCp932Char(0x10000));
        assertTrue(Cp932.isCp932Char('A'));
    }
}
