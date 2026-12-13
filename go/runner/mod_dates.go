//go:build hikarikitrunner

package main

import (
	"errors"

	"mileage-techno.com/hikarikit/dates"
)

func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var e *dates.Error
		if errors.As(err, &e) {
			return "!" + e.Kind.String(), true
		}
		return "", false
	})

	cal := func(a args, flagsAt, closedAt int) *dates.BusinessCalendar {
		return dates.NewBusinessCalendar(a.i(flagsAt)).WithClosedDays(a.dl(closedAt))
	}
	adjust := func(code int) (dates.Adjust, error) { return dates.AdjustOfCode(code) }

	add("dates.wareki.format", "date enum", "string", func(a args) (any, error) {
		st, err := enumCode(a.i(1), 0, 3)
		if err != nil {
			return nil, err
		}
		return dates.FormatStyle(a.d(0), dates.Style(st))
	})
	add("dates.wareki.parse", "string", "date", func(a args) (any, error) { return dates.Parse(a.s(0)) })
	add("dates.holidays.name_of", "date", "string", func(a args) (any, error) {
		n, err := dates.HolidayName(a.d(0))
		if err != nil || n == "" {
			return nil, err
		}
		return n, nil
	})
	add("dates.holidays.is_holiday", "date", "bool", func(a args) (any, error) { return dates.IsHoliday(a.d(0)) })
	add("dates.business_calendar.is_business_day", "date int list:date", "bool", func(a args) (any, error) {
		return cal(a, 1, 2).IsBusinessDay(a.d(0))
	})
	add("dates.business_calendar.add_business_days", "date int int list:date", "date", func(a args) (any, error) {
		return cal(a, 2, 3).AddBusinessDays(a.d(0), a.i(1))
	})
	add("dates.business_calendar.adjust", "date enum int list:date", "date", func(a args) (any, error) {
		m, err := adjust(a.i(1))
		if err != nil {
			return nil, err
		}
		return cal(a, 2, 3).Adjust(a.d(0), m)
	})
	add("dates.business_calendar.count_business_days", "date date int list:date", "int", func(a args) (any, error) {
		return cal(a, 2, 3).CountBusinessDays(a.d(0), a.d(1))
	})
	add("dates.business_calendar.payment_date", "date int int int enum int list:date", "date",
		func(a args) (any, error) {
			m, err := adjust(a.i(4))
			if err != nil {
				return nil, err
			}
			return cal(a, 5, 6).PaymentDate(a.d(0), a.i(1), a.i(2), a.i(3), m)
		})
	add("dates.business_calendar.nth_business_day_of_month", "int int int int list:date", "date",
		func(a args) (any, error) {
			return cal(a, 3, 4).NthBusinessDayOfMonth(a.i(0), a.i(1), a.i(2))
		})
	add("dates.ages.age", "date date", "int", func(a args) (any, error) { return dates.Age(a.d(0), a.d(1)) })
	add("dates.ages.school_entry_year", "date", "int", func(a args) (any, error) {
		return dates.SchoolEntryYear(a.d(0)), nil
	})
}
