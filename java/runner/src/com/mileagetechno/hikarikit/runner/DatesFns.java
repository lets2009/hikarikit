package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.d;
import static com.mileagetechno.hikarikit.runner.Reg.dates;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.date.Adjust;
import com.mileagetechno.hikarikit.date.Ages;
import com.mileagetechno.hikarikit.date.BusinessCalendar;
import com.mileagetechno.hikarikit.date.Holidays;
import com.mileagetechno.hikarikit.date.Wareki;
import com.mileagetechno.hikarikit.date.HikariKitDateException;

/** dates モジュール（hikarikit.date）の関数。 */
public final class DatesFns {
    private DatesFns() {
    }

    private static BusinessCalendar cal(Object[] a, int f) {
        return BusinessCalendar.of(i(a, f)).withClosedDays(dates(a, f + 1));
    }

    public static void register(Reg r) {
        r.addErrMap(e -> e instanceof HikariKitDateException ? "!" + ((HikariKitDateException) e).getKind().name() : null);
        r.add("dates.wareki.format", "date enum", "string", a -> {
            int k = i(a, 1);
            Wareki.Style[] st = Wareki.Style.values();
            if (k < 0 || k >= st.length) {
                throw Err.badEnum(k);
            }
            return Wareki.format(d(a, 0), st[k]);
        });
        r.add("dates.wareki.parse", "string", "date", a -> Wareki.parse(s(a, 0)));
        r.add("dates.holidays.name_of", "date", "string", a -> Holidays.nameOf(d(a, 0)));
        r.add("dates.holidays.is_holiday", "date", "bool", a -> Holidays.isHoliday(d(a, 0)));
        r.add("dates.business_calendar.is_business_day", "date int list:date", "bool",
                a -> cal(a, 1).isBusinessDay(d(a, 0)));
        r.add("dates.business_calendar.add_business_days", "date int int list:date", "date",
                a -> cal(a, 2).addBusinessDays(d(a, 0), i(a, 1)));
        r.add("dates.business_calendar.adjust", "date enum int list:date", "date",
                a -> cal(a, 2).adjust(d(a, 0), Adjust.ofCode(i(a, 1))));
        r.add("dates.business_calendar.count_business_days", "date date int list:date", "int",
                a -> cal(a, 2).countBusinessDays(d(a, 0), d(a, 1)));
        r.add("dates.business_calendar.payment_date", "date int int int enum int list:date", "date",
                a -> cal(a, 5).paymentDate(d(a, 0), i(a, 1), i(a, 2), i(a, 3), Adjust.ofCode(i(a, 4))));
        r.add("dates.business_calendar.nth_business_day_of_month", "int int int int list:date", "date",
                a -> cal(a, 3).nthBusinessDayOfMonth(i(a, 0), i(a, 1), i(a, 2)));
        r.add("dates.ages.age", "date date", "int", a -> Ages.age(d(a, 0), d(a, 1)));
        r.add("dates.ages.school_entry_year", "date", "int", a -> Ages.schoolEntryYear(d(a, 0)));
    }
}
