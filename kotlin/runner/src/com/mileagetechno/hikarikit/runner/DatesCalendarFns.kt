package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.datescalendar.CompanyCalendar
import com.mileagetechno.hikarikit.datescalendar.HikariKitCalendarException
import com.mileagetechno.hikarikit.datescalendar.HolidayList

/** dates_calendar モジュール（hikarikit.datescalendar）の関数。 */
object DatesCalendarFns {
    @JvmStatic
    fun register(r: Reg) {
        // 場所つきの誤り（!INVALID@yearly:2。場所が空文字でも @ は付ける。null なら付けない）を先に見る
        r.addErrMapFirst { e -> if (e is HikariKitCalendarException && e.where != null) "!" + e.kind.name + "@" + e.where else null }
        r.add("dates.calendar.normalize", "string", "string") { a -> CompanyCalendar.normalize(argS(a, 0)) }
        r.add("dates.calendar.is_business_day", "date string", "bool") { a -> CompanyCalendar.isBusinessDay(argD(a, 0), argS(a, 1)) }
        r.add("dates.calendar.closed_reason", "date string", "string") { a -> CompanyCalendar.closedReason(argD(a, 0), argS(a, 1)) }
        r.add("dates.calendar.next_business_day", "date string", "date") { a -> CompanyCalendar.nextBusinessDay(argD(a, 0), argS(a, 1)) }
        r.add("dates.calendar.prev_business_day", "date string", "date") { a -> CompanyCalendar.prevBusinessDay(argD(a, 0), argS(a, 1)) }
        r.add("dates.calendar.add_business_days", "date int string", "date") { a -> CompanyCalendar.addBusinessDays(argD(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("dates.calendar.adjust", "date enum string", "date") { a -> CompanyCalendar.adjust(argD(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("dates.calendar.count_business_days", "date date string", "int") { a -> CompanyCalendar.countBusinessDays(argD(a, 0), argD(a, 1), argS(a, 2)) }
        r.add("dates.calendar.list_business_days", "date date string", "list:date") { a -> CompanyCalendar.listBusinessDays(argD(a, 0), argD(a, 1), argS(a, 2)) }
        r.add("dates.calendar.list_closed_days", "date date string", "table") { a -> CompanyCalendar.listClosedDays(argD(a, 0), argD(a, 1), argS(a, 2)) }
        r.add("dates.calendar.business_days_in_month", "int int string", "int") { a -> CompanyCalendar.businessDaysInMonth(argI(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("dates.calendar.nth_business_day", "int int int string", "date") { a -> CompanyCalendar.nthBusinessDay(argI(a, 0), argI(a, 1), argI(a, 2), argS(a, 3)) }
        r.add("dates.calendar.last_business_day", "int int string", "date") { a -> CompanyCalendar.lastBusinessDay(argI(a, 0), argI(a, 1), argS(a, 2)) }
        r.add("dates.calendar.add_business_minutes", "string int string string", "string") { a -> CompanyCalendar.addBusinessMinutes(argS(a, 0), argI(a, 1), argS(a, 2), argS(a, 3)) }
        r.add("dates.calendar.business_minutes_between", "string string string string", "int") { a -> CompanyCalendar.businessMinutesBetween(argS(a, 0), argS(a, 1), argS(a, 2), argS(a, 3)) }
        r.add("dates.holidays.list_year", "int", "table") { a -> HolidayList.listYear(argI(a, 0)) }
        r.add("dates.holidays.list_range", "date date", "table") { a -> HolidayList.listRange(argD(a, 0), argD(a, 1)) }
        r.add("dates.holidays.next_holiday", "date", "table") { a -> listOf(HolidayList.nextHoliday(argD(a, 0))) }
    }
}
