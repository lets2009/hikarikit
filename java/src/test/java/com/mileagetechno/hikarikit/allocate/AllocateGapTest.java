package com.mileagetechno.hikarikit.allocate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import org.junit.jupiter.api.Test;

class AllocateGapTest {
    @Test
    void 値引きが明細の合計を超えると不正() {
        HikariKitError e = assertThrows(HikariKitError.class, () -> Split.discountShares(Arrays.asList(100L, 200L), 301L, 0));
        assertEquals(ErrorKind.INVALID, e.getKind());
    }
}
