package com.mileagetechno.hikarikit.encoding;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import org.junit.jupiter.api.Test;

/** CP932 の 1 文字の変換の入口（負のコードポイント・BMP の外）の守り。 */
class EncodingBranchTest {
    @Test
    void 負のコードポイントと_BMP_の外は表せない() {
        assertNull(Cp932.encodeChar(-1));
        assertNull(Cp932.encodeChar(0x10000));
        assertEquals(-1, Cp932.charWidth(-1));
        assertEquals(-1, Cp932.charWidth(0x10000));
    }

    @Test
    void 半角と全角のバイト数() {
        assertArrayEquals(new byte[] {0x41}, Cp932.encodeChar('A'));
        assertArrayEquals(new byte[] {(byte) 0xB1}, Cp932.encodeChar(0xFF71));
        assertArrayEquals(new byte[] {(byte) 0x82, (byte) 0xA0}, Cp932.encodeChar(0x3042));
        assertEquals(1, Cp932.charWidth('A'));
        assertEquals(1, Cp932.charWidth(0xFF71));
        assertEquals(2, Cp932.charWidth(0x3042));
        assertEquals(-1, Cp932.charWidth(0x1F600));
    }
}
