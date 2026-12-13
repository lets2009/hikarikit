package datescalendar

import (
	"errors"
	"testing"
	"time"

	cal "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/vectors"
)

// D は正解表の日付の引数。存在しない日は INVALID。
func D(s string) time.Time {
	return vectors.Must(cal.DateOf(vectors.Must(cal.ParseISO(s))))
}

// classify はエラーを !RANGE・!INVALID・!PARSE・!INVALID@場所 にする。
func classify(err error) string {
	var ce *CalendarError
	if errors.As(err, &ce) {
		if ce.Where != nil {
			return "!INVALID@" + *ce.Where
		}
		return "!INVALID"
	}
	if k := cal.KindName(err); k != "" {
		return "!" + k
	}
	panic(err)
}

func opt(s string, ok bool, err error) any {
	if err != nil {
		panic(err)
	}
	if !ok {
		return nil
	}
	return s
}

func TestDatesCalendarVectors(t *testing.T) {
	I := vectors.Int
	fns := map[string]vectors.Fn{
		"dates.calendar.normalize":         func(a [5]string) any { return vectors.Must(Normalize(a[0])) },
		"dates.calendar.is_business_day":   func(a [5]string) any { return vectors.Must(IsBusinessDay(D(a[0]), a[1])) },
		"dates.calendar.closed_reason":     func(a [5]string) any { r, ok, err := ClosedReason(D(a[0]), a[1]); return opt(r, ok, err) },
		"dates.calendar.next_business_day": func(a [5]string) any { return vectors.Must(NextBusinessDay(D(a[0]), a[1])) },
		"dates.calendar.prev_business_day": func(a [5]string) any { return vectors.Must(PrevBusinessDay(D(a[0]), a[1])) },
		"dates.calendar.add_business_days": func(a [5]string) any {
			return vectors.Must(AddBusinessDays(D(a[0]), I(a[1]), a[2]))
		},
		"dates.calendar.adjust": func(a [5]string) any { return vectors.Must(Adjust(D(a[0]), I(a[1]), a[2])) },
		"dates.calendar.count_business_days": func(a [5]string) any {
			return vectors.Must(CountBusinessDays(D(a[0]), D(a[1]), a[2]))
		},
		"dates.calendar.list_business_days": func(a [5]string) any {
			return vectors.Must(ListBusinessDays(D(a[0]), D(a[1]), a[2]))
		},
		"dates.calendar.list_closed_days": func(a [5]string) any {
			return vectors.Must(ListClosedDays(D(a[0]), D(a[1]), a[2]))
		},
		"dates.calendar.business_days_in_month": func(a [5]string) any {
			return vectors.Must(BusinessDaysInMonth(I(a[0]), I(a[1]), a[2]))
		},
		"dates.calendar.nth_business_day": func(a [5]string) any {
			return vectors.Must(NthBusinessDay(I(a[0]), I(a[1]), I(a[2]), a[3]))
		},
		"dates.calendar.last_business_day": func(a [5]string) any {
			return vectors.Must(LastBusinessDay(I(a[0]), I(a[1]), a[2]))
		},
		"dates.calendar.add_business_minutes": func(a [5]string) any {
			return vectors.Must(AddBusinessMinutes(a[0], I(a[1]), a[2], a[3]))
		},
		"dates.calendar.business_minutes_between": func(a [5]string) any {
			return vectors.Must(BusinessMinutesBetween(a[0], a[1], a[2], a[3]))
		},
		"dates.holidays.list_year":  func(a [5]string) any { return vectors.Must(ListYear(I(a[0]))) },
		"dates.holidays.list_range": func(a [5]string) any { return vectors.Must(ListRange(D(a[0]), D(a[1]))) },
		"dates.holidays.next_holiday": func(a [5]string) any {
			return [][]string{vectors.Must(NextHoliday(D(a[0])))}
		},
	}
	if len(fns) != 18 {
		t.Fatalf("関数の数 %d（18 のはず）", len(fns))
	}
	tables := []string{"dates_ext_calendar_def.tsv", "dates_ext_calendar_move.tsv", "dates_ext_calendar_count.tsv",
		"dates_ext_holidays.tsv", "dates_ext_hours.tsv"}
	n := vectors.RunFunctions(t, tables, fns, classify)
	if n < 1500 {
		t.Errorf("照合した行が少なすぎます: %d", n)
	}
	t.Logf("照合した行: %d", n)
}

func TestAPI(t *testing.T) {
	_, err := Normalize("base=std;yearly=12-29..01-03,13-01")
	var ce *CalendarError
	if !errors.As(err, &ce) || ce.Where == nil || *ce.Where != "yearly:2" {
		t.Errorf("場所つきの INVALID のはず: %v", err)
	}
	_, err = Normalize("foo=1")
	if !errors.As(err, &ce) || ce.Where == nil || *ce.Where != "foo" {
		t.Errorf("場所 foo のはず: %v", err)
	}
	d, err := AddBusinessDays(time.Date(2026, 12, 25, 0, 0, 0, 0, time.UTC), 3, "base=std")
	if err != nil || !d.Equal(time.Date(2026, 12, 30, 0, 0, 0, 0, time.UTC)) {
		t.Errorf("AddBusinessDays: %v %v", d, err)
	}
	_, ok, _ := ClosedReason(time.Date(2026, 12, 10, 0, 0, 0, 0, time.UTC), "base=std")
	if ok {
		t.Errorf("営業日のはず")
	}
	r, _ := NextHoliday(time.Date(2026, 12, 9, 0, 0, 0, 0, time.UTC))
	if r[0] != "2027-01-01" || r[1] != "元日" {
		t.Errorf("NextHoliday: %v", r)
	}
}
