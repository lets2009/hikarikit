package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.datestext.DateText

/** dates_text モジュール（hikarikit.datestext）の関数。 */
object DatesTextFns {
    @JvmStatic
    fun register(r: Reg) {
        r.add("dates.text.parse_date", "string", "date") { a -> DateText.parseDate(argS(a, 0)) }
        r.add("dates.text.format_date", "date string", "string") { a -> DateText.formatDate(argD(a, 0), argS(a, 1)) }
        r.add("dates.text.format_range", "date date enum", "string") { a -> DateText.formatRange(argD(a, 0), argD(a, 1), argI(a, 2)) }
        r.add("dates.text.parse_year_month", "string", "string") { a -> DateText.parseYearMonth(argS(a, 0)) }
        r.add("dates.text.format_year_month", "string enum", "string") { a -> DateText.formatYearMonth(argS(a, 0), argI(a, 1)) }
    }
}
