package com.mileagetechno.hikarikit.allocate;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.ErrorKind;
import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

/** 値引きの配分（公開の discountShares）の入口の守りと、値引き 0 の扱い。 */
class AllocateBranchTest {
    private static ErrorKind kindOf(List<Long> amounts, long discount) {
        return assertThrows(HikariKitError.class, () -> Split.discountShares(amounts, discount, 0)).getKind();
    }

    @Test
    void 明細が空_負の金額_負の値引きは不正() {
        assertEquals(ErrorKind.INVALID, kindOf(new ArrayList<Long>(), 0L));
        assertEquals(ErrorKind.INVALID, kindOf(Arrays.asList(100L, -1L), 10L));
        assertEquals(ErrorKind.INVALID, kindOf(Arrays.asList(100L, 200L), -1L));
    }

    @Test
    void 値引き0は全部0で合計0でも通る() {
        assertEquals(Arrays.asList(0L, 0L), Split.discountShares(Arrays.asList(100L, 200L), 0L, 0));
        assertEquals(Arrays.asList(0L, 0L), Split.discountShares(Arrays.asList(0L, 0L), 0L, 3));
    }

    @Test
    void 値引きの配りは余りを最大剰余から() {
        assertEquals(Arrays.asList(0L, 1L, 1L), Split.discountShares(Arrays.asList(1L, 1L, 1L), 2L, 2));
        assertEquals(Arrays.asList(1L, 1L, 0L), Split.discountShares(Arrays.asList(1L, 1L, 1L), 2L, 1));
        assertEquals(Arrays.asList(1L, 1L, 0L), Split.discountShares(Arrays.asList(1L, 1L, 1L), 2L, 0));
    }
}
