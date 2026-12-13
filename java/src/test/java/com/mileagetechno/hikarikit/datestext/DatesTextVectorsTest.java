package com.mileagetechno.hikarikit.datestext;

import static com.mileagetechno.hikarikit.ExtVectors.check;
import static com.mileagetechno.hikarikit.ExtVectors.date;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

import com.mileagetechno.hikarikit.ExtVectors.Call;
import com.mileagetechno.hikarikit.date.HikariKitDateException;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.Map;
import org.junit.jupiter.api.Test;

/** 日付の読み書きモジュールのテスト（全言語共通の正解表 dates_ext_text_*.tsv を、全関数・全件で照合）。 */
class DatesTextVectorsTest {
    @Test
    void 全関数の正解表() throws Exception {
        Map<String, Call> f = new HashMap<>();
        f.put("dates.text.parse_date", (a, b, c, d, e) -> DateText.parseDate(a));
        f.put("dates.text.format_date", (a, b, c, d, e) -> DateText.formatDate(date(a), b));
        f.put("dates.text.format_range", (a, b, c, d, e) -> DateText.formatRange(date(a), date(b), Integer.parseInt(c)));
        f.put("dates.text.parse_year_month", (a, b, c, d, e) -> DateText.parseYearMonth(a));
        f.put("dates.text.format_year_month", (a, b, c, d, e) -> DateText.formatYearMonth(a, Integer.parseInt(b)));
        assertEquals(5, f.size());
        int n = check(f, "dates_ext_text_parse.tsv", "dates_ext_text_format.tsv");
        assertTrue(n > 800, "照合した行数: " + n);
        System.out.println("dates_text: 5 関数・" + n + " 行を照合");
    }

    @Test
    void いくつかの値() {
        assertEquals(LocalDate.of(2026, 12, 10), DateText.parseDate("令和8年12月10日(木)"));
        assertEquals(LocalDate.of(2026, 12, 10), DateText.parseDate("２０２６／１２／１０".replace('／', '/')));
        assertEquals("2026年12月10日", DateText.formatDate(LocalDate.of(2026, 12, 10), "yyyy\"年\"m\"月\"d\"日\""));
        assertEquals("2026-12", DateText.parseYearMonth("令和8年12月"));
        assertEquals("R8.12", DateText.formatYearMonth("2026-12", DateText.YM_ABBR));
    }

    @Test
    void エラーの種類() {
        HikariKitDateException e = assertThrows(HikariKitDateException.class, () -> DateText.parseDate("ほげ"));
        assertEquals(HikariKitDateException.Kind.PARSE, e.getKind());
        e = assertThrows(HikariKitDateException.class, () -> DateText.parseDate("2026年2月30日"));
        assertEquals(HikariKitDateException.Kind.INVALID, e.getKind());
        e = assertThrows(HikariKitDateException.class, () -> DateText.parseDate("明治5年12月3日"));
        assertEquals(HikariKitDateException.Kind.RANGE, e.getKind());
    }
}
