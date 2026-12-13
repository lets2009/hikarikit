package com.mileagetechno.hikarikit.ratio;

import static org.junit.jupiter.api.Assertions.assertThrows;

import com.mileagetechno.hikarikit.bizcore.HikariKitError;
import java.util.Arrays;
import java.util.List;
import org.junit.jupiter.api.Test;

class RatioGapTest {
    @Test
    void 期の書き方に数字以外があると不正() {
        List<List<String>> t1 = Arrays.asList(Arrays.asList("20x0", "5"), Arrays.asList("2021", "6"));
        assertThrows(HikariKitError.class, () -> Rate.seriesChange(t1, 1, 2, 0));
        List<List<String>> t2 = Arrays.asList(Arrays.asList("2020", "5"), Arrays.asList("2021"));
        assertThrows(HikariKitError.class, () -> Rate.seriesChange(t2, 1, 2, 0));
    }
}
