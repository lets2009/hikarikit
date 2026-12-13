package com.mileagetechno.hikarikit.encoding;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import org.junit.jupiter.api.Test;

class EncodingGapTest {
    @Test
    void 変換表の項目が多すぎると範囲の外() {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < 100000; i++) {
            sb.append(';');
        }
        String table = sb.toString(); // 項目 100001 個
        assertEquals(ErrorKind.RANGE, assertThrows(HikariKitError.class, () -> Custom.encode("", table, 0)).getKind());
    }
}
