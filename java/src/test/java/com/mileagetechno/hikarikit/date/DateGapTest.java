package com.mileagetechno.hikarikit.date;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class DateGapTest {
    @Test
    void カレンダーの休みの指定を返す() {
        assertEquals(BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN,
                BusinessCalendar.of(BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN).flags());
    }

    @Test
    void 休みを営業日に寄せる_前の営業日で月をまたぐなら後ろへ() {
        BusinessCalendar c = BusinessCalendar.of(BusinessCalendar.OFF_SAT | BusinessCalendar.OFF_SUN);
        // 2026-08-01（土）: 前の営業日 07-31 は月をまたぐので 08-03（月）
        assertEquals(LocalDate.of(2026, 8, 3), c.adjust(LocalDate.of(2026, 8, 1), Adjust.MODIFIED_PRECEDING));
        // 2026-08-08（土）: 前の営業日 08-07
        assertEquals(LocalDate.of(2026, 8, 7), c.adjust(LocalDate.of(2026, 8, 8), Adjust.MODIFIED_PRECEDING));
    }
}
