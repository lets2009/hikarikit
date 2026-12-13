package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.date.Adjust
import com.mileagetechno.hikarikit.date.Ages
import com.mileagetechno.hikarikit.date.BusinessCalendar
import com.mileagetechno.hikarikit.date.Holidays
import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.date.Wareki

/** dates モジュール（hikarikit.date）の関数。 */
object DatesFns {
    private fun cal(a: Array<Any?>, f: Int): BusinessCalendar = BusinessCalendar.of(argI(a, f)).withClosedDays(argDates(a, f + 1))

    @JvmStatic
    fun register(r: Reg) {
        r.addErrMap { e -> if (e is HikariKitDateException) "!" + e.kind.name else null }
        r.add("dates.wareki.format", "date enum", "string") { a -> Wareki.format(argD(a, 0), byIndex(Wareki.Style.values(), argI(a, 1))) }
        r.add("dates.wareki.parse", "string", "date") { a -> Wareki.parse(argS(a, 0)) }
        r.add("dates.holidays.name_of", "date", "string") { a -> Holidays.nameOf(argD(a, 0)) }
        r.add("dates.holidays.is_holiday", "date", "bool") { a -> Holidays.isHoliday(argD(a, 0)) }
        r.add("dates.business_calendar.is_business_day", "date int list:date", "bool") { a -> cal(a, 1).isBusinessDay(argD(a, 0)) }
        r.add("dates.business_calendar.add_business_days", "date int int list:date", "date") { a ->
            cal(a, 2).addBusinessDays(argD(a, 0), argI(a, 1))
        }
        r.add("dates.business_calendar.adjust", "date enum int list:date", "date") { a ->
            cal(a, 2).adjust(argD(a, 0), Adjust.ofCode(argI(a, 1)))
        }
        r.add("dates.business_calendar.count_business_days", "date date int list:date", "int") { a ->
            cal(a, 2).countBusinessDays(argD(a, 0), argD(a, 1))
        }
        r.add("dates.business_calendar.payment_date", "date int int int enum int list:date", "date") { a ->
            cal(a, 5).paymentDate(argD(a, 0), argI(a, 1), argI(a, 2), argI(a, 3), Adjust.ofCode(argI(a, 4)))
        }
        r.add("dates.business_calendar.nth_business_day_of_month", "int int int int list:date", "date") { a ->
            cal(a, 3).nthBusinessDayOfMonth(argI(a, 0), argI(a, 1), argI(a, 2))
        }
        r.add("dates.ages.age", "date date", "int") { a -> Ages.age(argD(a, 0), argD(a, 1)) }
        r.add("dates.ages.school_entry_year", "date", "int") { a -> Ages.schoolEntryYear(argD(a, 0)) }
    }
}
