package com.mileagetechno.hikarikit.date;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;

class BusinessCalendarTest {

    private static void check(List<String> ng, Object expect, Object got, String label) {
        if (!String.valueOf(expect).equals(String.valueOf(got))) {
            ng.add(label + " 期待=" + expect + " 結果=" + got);
        }
    }

    /** 日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）。 */
    private static Object ev(java.util.concurrent.Callable<Object> f) {
        try {
            return f.call();
        } catch (HikariKitDateException e) {
            return e.getKind().name();
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    @Test
    void 営業日の判定() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("bd_is.csv")) {
            Object got = ev(() -> Vectors.calendar(r[1], r[2]).isBusinessDay(LocalDate.parse(r[0])));
            check(ng, r[3], got instanceof Boolean ? ((Boolean) got ? 1 : 0) : got, "is " + r[0] + " flags=" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void n営業日後() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("bd_add.csv")) {
            Object got = ev(() -> Vectors.calendar(r[2], r[3]).addBusinessDays(LocalDate.parse(r[0]), Integer.parseInt(r[1])));
            check(ng, r[4], got, "add " + r[0] + " n=" + r[1] + " flags=" + r[2]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 寄せ() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("bd_adjust.csv")) {
            Object got = ev(() -> Vectors.calendar(r[2], r[3]).adjust(LocalDate.parse(r[0]), Adjust.ofCode(Integer.parseInt(r[1]))));
            check(ng, r[4], got, "adjust " + r[0] + " mode=" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 営業日数() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("bd_count.csv")) {
            Object got = ev(() -> Vectors.calendar(r[2], r[3]).countBusinessDays(LocalDate.parse(r[0]), LocalDate.parse(r[1])));
            check(ng, r[4], got, "count " + r[0] + "〜" + r[1]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 締め日と支払日() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("payment.csv")) {
            Object got = ev(() -> Vectors.calendar(r[5], r[6]).paymentDate(LocalDate.parse(r[0]),
                    Integer.parseInt(r[1]), Integer.parseInt(r[2]), Integer.parseInt(r[3]),
                    Adjust.ofCode(Integer.parseInt(r[4]))));
            check(ng, r[7], got, "payment " + String.join(",", r));
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
    }

    @Test
    void 月のn番目の営業日() throws Exception {
        List<String> ng = new ArrayList<>();
        for (String[] r : Vectors.read("bd_nth.csv")) {
            String got;
            try {
                got = Vectors.calendar(r[3], r[4]).nthBusinessDayOfMonth(
                        Integer.parseInt(r[0]), Integer.parseInt(r[1]), Integer.parseInt(r[2])).toString();
            } catch (HikariKitDateException e) {
                got = e.getKind().name();
            }
            check(ng, r[5], got, "nth " + r[0] + "-" + r[1] + " n=" + r[2] + " flags=" + r[3]);
        }
        assertTrue(ng.isEmpty(), () -> String.join("\n", ng));
        assertEquals(LocalDate.of(2026, 12, 28), BusinessCalendar.GOVERNMENT.lastBusinessDayOfMonth(2026, 12));
        assertEquals(LocalDate.of(2027, 1, 4), BusinessCalendar.GOVERNMENT.firstBusinessDayOfMonth(2027, 1));
    }

    @Test
    void エラー() {
        assertEquals(HikariKitDateException.Kind.RANGE, assertThrows(HikariKitDateException.class,
                () -> BusinessCalendar.STANDARD.isBusinessDay(LocalDate.of(2100, 1, 4))).getKind());
        assertTrue(BusinessCalendar.of(0).isBusinessDay(LocalDate.of(2100, 1, 4)));
        assertThrows(HikariKitDateException.class,
                () -> BusinessCalendar.STANDARD.addBusinessDays(LocalDate.of(2099, 12, 30), 5));
        assertThrows(HikariKitDateException.class, () -> Adjust.ofCode(9));
        assertThrows(HikariKitDateException.class,
                () -> BusinessCalendar.STANDARD.paymentDate(LocalDate.of(2026, 1, 1), -1, 1, 0, Adjust.NONE));
        // 毎日休み → 無限ループせず INVALID
        List<LocalDate> all = new ArrayList<>();
        for (LocalDate d = LocalDate.of(2026, 1, 1); d.getYear() == 2026; d = d.plusDays(1)) {
            all.add(d);
        }
        all.add(LocalDate.of(2027, 1, 1));
        assertEquals(HikariKitDateException.Kind.INVALID, assertThrows(HikariKitDateException.class,
                () -> BusinessCalendar.of(0).withClosedDays(all).addBusinessDays(LocalDate.of(2025, 12, 31), 1)).getKind());
    }
}
