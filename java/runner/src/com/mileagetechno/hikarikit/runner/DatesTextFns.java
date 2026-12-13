package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.d;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.datestext.DateText;

/** dates_text モジュール（hikarikit.datestext）の関数。 */
public final class DatesTextFns {
    private DatesTextFns() {
    }

    public static void register(Reg r) {
        r.add("dates.text.parse_date", "string", "date", a -> DateText.parseDate(s(a, 0)));
        r.add("dates.text.format_date", "date string", "string", a -> DateText.formatDate(d(a, 0), s(a, 1)));
        r.add("dates.text.format_range", "date date enum", "string", a -> DateText.formatRange(d(a, 0), d(a, 1), i(a, 2)));
        r.add("dates.text.parse_year_month", "string", "string", a -> DateText.parseYearMonth(s(a, 0)));
        r.add("dates.text.format_year_month", "string enum", "string", a -> DateText.formatYearMonth(s(a, 0), i(a, 1)));
    }
}
