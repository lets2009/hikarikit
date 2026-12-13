package com.mileagetechno.hikarikit.date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

class HolidaysTest {

    @Test
    void 内閣府の表と全日一致する() throws Exception {
        Map<LocalDate, String> expect = new HashMap<>();
        int maxYear = 0;
        for (String[] r : Vectors.read("holidays.csv")) {
            LocalDate d = LocalDate.parse(r[0]);
            expect.put(d, r[1]);
            maxYear = Math.max(maxYear, d.getYear());
        }
        List<String> ng = new ArrayList<>();
        int days = 0;
        for (LocalDate d = LocalDate.of(Holidays.MIN_YEAR, 1, 1); d.getYear() <= maxYear; d = d.plusDays(1)) {
            String e = expect.get(d);
            String g = Holidays.nameOf(d);
            if (e == null ? g != null : !e.equals(g)) {
                ng.add(d + " 期待=" + e + " 結果=" + g);
            }
            if (Holidays.isHoliday(d) != (e != null)) {
                ng.add(d + " isHoliday");
            }
            days++;
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng.subList(0, Math.min(20, ng.size()))));
        assertTrue(days > 26000);
    }

    @Test
    void 範囲外はRANGE() {
        HikariKitDateException e = assertThrows(HikariKitDateException.class, () -> Holidays.nameOf(LocalDate.of(1954, 12, 31)));
        assertEquals(HikariKitDateException.Kind.RANGE, e.getKind());
        assertThrows(HikariKitDateException.class, () -> Holidays.isHoliday(LocalDate.of(2100, 1, 1)));
    }

    @Test
    void 公表前の年は予測として妥当な数() {
        for (int y = 2028; y <= Holidays.MAX_YEAR; y++) {
            int cnt = 0;
            for (LocalDate d = LocalDate.of(y, 1, 1); d.getYear() == y; d = d.plusDays(1)) {
                if (Holidays.isHoliday(d)) {
                    cnt++;
                }
            }
            assertTrue(cnt >= 16 && cnt <= 22, y + " 年 " + cnt);
        }
        assertEquals("成人の日", Holidays.nameOf(LocalDate.of(2028, 1, 10)));
        assertEquals("休日", Holidays.nameOf(LocalDate.of(2032, 9, 21)));
    }
}
