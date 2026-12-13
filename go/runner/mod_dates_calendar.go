//go:build hikarikitrunner

package main

import (
	"errors"

	cc "mileage-techno.com/hikarikit/dates_calendar"
)

// 会社のカレンダー・祝日の一覧・営業時間（dates_calendar）の関数。定義の誤りは !INVALID@場所。
func init() {
	classifiers = append(classifiers, func(err error) (string, bool) {
		var ce *cc.CalendarError
		if errors.As(err, &ce) {
			if ce.Where != nil {
				return "!INVALID@" + *ce.Where, true
			}
			return "!INVALID", true
		}
		return "", false
	})

	add("dates.calendar.normalize", "string", "string", func(a args) (any, error) { return cc.Normalize(a.s(0)) })
	add("dates.calendar.is_business_day", "date string", "bool", func(a args) (any, error) {
		return cc.IsBusinessDay(a.d(0), a.s(1))
	})
	add("dates.calendar.closed_reason", "date string", "string", func(a args) (any, error) {
		r, ok, err := cc.ClosedReason(a.d(0), a.s(1))
		if err != nil || !ok {
			return nil, err
		}
		return r, nil
	})
	add("dates.calendar.next_business_day", "date string", "date", func(a args) (any, error) {
		return cc.NextBusinessDay(a.d(0), a.s(1))
	})
	add("dates.calendar.prev_business_day", "date string", "date", func(a args) (any, error) {
		return cc.PrevBusinessDay(a.d(0), a.s(1))
	})
	add("dates.calendar.add_business_days", "date int string", "date", func(a args) (any, error) {
		return cc.AddBusinessDays(a.d(0), a.i(1), a.s(2))
	})
	add("dates.calendar.adjust", "date enum string", "date", func(a args) (any, error) {
		return cc.Adjust(a.d(0), a.i(1), a.s(2))
	})
	add("dates.calendar.count_business_days", "date date string", "int", func(a args) (any, error) {
		return cc.CountBusinessDays(a.d(0), a.d(1), a.s(2))
	})
	add("dates.calendar.list_business_days", "date date string", "list:date", func(a args) (any, error) {
		return cc.ListBusinessDays(a.d(0), a.d(1), a.s(2))
	})
	add("dates.calendar.list_closed_days", "date date string", "table", func(a args) (any, error) {
		return cc.ListClosedDays(a.d(0), a.d(1), a.s(2))
	})
	add("dates.calendar.business_days_in_month", "int int string", "int", func(a args) (any, error) {
		return cc.BusinessDaysInMonth(a.i(0), a.i(1), a.s(2))
	})
	add("dates.calendar.nth_business_day", "int int int string", "date", func(a args) (any, error) {
		return cc.NthBusinessDay(a.i(0), a.i(1), a.i(2), a.s(3))
	})
	add("dates.calendar.last_business_day", "int int string", "date", func(a args) (any, error) {
		return cc.LastBusinessDay(a.i(0), a.i(1), a.s(2))
	})
	add("dates.calendar.add_business_minutes", "string int string string", "string", func(a args) (any, error) {
		return cc.AddBusinessMinutes(a.s(0), a.i(1), a.s(2), a.s(3))
	})
	add("dates.calendar.business_minutes_between", "string string string string", "int", func(a args) (any, error) {
		return cc.BusinessMinutesBetween(a.s(0), a.s(1), a.s(2), a.s(3))
	})
	add("dates.holidays.list_year", "int", "table", func(a args) (any, error) { return cc.ListYear(a.i(0)) })
	add("dates.holidays.list_range", "date date", "table", func(a args) (any, error) {
		return cc.ListRange(a.d(0), a.d(1))
	})
	add("dates.holidays.next_holiday", "date", "table", func(a args) (any, error) {
		r, err := cc.NextHoliday(a.d(0))
		if err != nil {
			return nil, err
		}
		return [][]string{r}, nil
	})
}
