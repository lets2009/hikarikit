package com.mileagetechno.hikarikit.date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class WarekiTest {

    @Test
    void 書式() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("wareki.csv")) {
            LocalDate d = LocalDate.parse(r[0]);
            for (Wareki.Style st : Wareki.Style.values()) {
                String expect = r[1 + st.ordinal()];
                String got;
                try {
                    got = Wareki.format(d, st);
                } catch (HikariKitDateException e) {
                    got = e.getKind().name();
                }
                if (!expect.equals(got)) {
                    ng.add(r[0] + " " + st + " 期待=" + expect + " 結果=" + got);
                }
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 読み取り() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("wareki_parse.csv")) {
            String got;
            try {
                got = Wareki.parse(r[0]).toString();
            } catch (HikariKitDateException e) {
                got = e.getKind().name();
            }
            if (!r[1].equals(got)) {
                ng.add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
            }
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 元号と年() {
        assertEquals(Era.REIWA, Wareki.eraOf(LocalDate.of(2019, 5, 1)));
        assertEquals(1, Wareki.eraYear(LocalDate.of(2019, 5, 1)));
        assertEquals(LocalDate.of(1989, 1, 7), Wareki.toDate(Era.SHOWA, 64, 1, 7));
        assertEquals(HikariKitDateException.Kind.INVALID,
                assertThrows(HikariKitDateException.class, () -> Wareki.toDate(Era.SHOWA, 64, 1, 8)).getKind());
        assertEquals(HikariKitDateException.Kind.PARSE,
                assertThrows(HikariKitDateException.class, () -> Wareki.parse(null)).getKind());
        assertEquals("令和8年12月8日", Wareki.format(LocalDate.of(2026, 12, 8)));
        assertEquals(5, Era.REIWA.code());
    }
}
