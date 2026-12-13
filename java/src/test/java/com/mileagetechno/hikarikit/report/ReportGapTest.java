package com.mileagetechno.hikarikit.report;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import org.junit.jupiter.api.Test;

class ReportGapTest {
    @Test
    void 列のない行だけの表は不正() {
        List<List<String>> rows = Arrays.asList(Collections.<String>emptyList());
        assertThrows(HikariKitError.class, () -> Util.rect(rows));
    }
}
