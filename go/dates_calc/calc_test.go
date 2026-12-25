package datescalc

import (
	"errors"
	"testing"
	"time"

	"mileage-techno.com/hikarikit/dates"
	"mileage-techno.com/hikarikit/internal/vectors"
)

// D は正解表の日付の引数。存在しない日は INVALID（実行役の取り決めと同じ）。
func D(s string) time.Time {
	n := vectors.Must(ParseISO(s))
	return vectors.Must(DateOf(n))
}

func classify(err error) string {
	var e *dates.Error
	if errors.As(err, &e) {
		return "!" + e.Kind.String()
	}
	panic(err)
}

type fn = vectors.Fn

var I = vectors.Int

func TestDatesCalcVectors(t *testing.T) {
	tables := []string{}
	for _, n := range []string{"weekday", "add", "diff", "month", "week", "fiscal", "period", "era"} {
		tables = append(tables, "dates_ext_calc_"+n+".tsv")
	}
	fns := map[string]fn{
		"dates.calc.weekday":      func(a [5]string) any { return vectors.Must(Weekday(D(a[0]), I(a[1]))) },
		"dates.calc.weekday_name": func(a [5]string) any { return vectors.Must(WeekdayName(D(a[0]), I(a[1]))) },
		"dates.calc.is_weekend":   func(a [5]string) any { return vectors.Must(IsWeekend(D(a[0]))) },
		"dates.calc.next_weekday": func(a [5]string) any {
			return vectors.Must(NextWeekday(D(a[0]), I(a[1]), a[2] == "true"))
		},
		"dates.calc.prev_weekday": func(a [5]string) any {
			return vectors.Must(PrevWeekday(D(a[0]), I(a[1]), a[2] == "true"))
		},
		"dates.calc.nth_weekday": func(a [5]string) any {
			return vectors.Must(NthWeekday(I(a[0]), I(a[1]), I(a[2]), I(a[3])))
		},
		"dates.calc.add_days":   func(a [5]string) any { return vectors.Must(AddDays(D(a[0]), I(a[1]))) },
		"dates.calc.add_weeks":  func(a [5]string) any { return vectors.Must(AddWeeks(D(a[0]), I(a[1]))) },
		"dates.calc.add_months": func(a [5]string) any { return vectors.Must(AddMonths(D(a[0]), I(a[1]), I(a[2]))) },
		"dates.calc.add_years":  func(a [5]string) any { return vectors.Must(AddYears(D(a[0]), I(a[1]), I(a[2]))) },
		"dates.calc.add_ymd": func(a [5]string) any {
			return vectors.Must(AddYMD(D(a[0]), I(a[1]), I(a[2]), I(a[3]), I(a[4])))
		},
		"dates.calc.diff_days":        func(a [5]string) any { return vectors.Must(DiffDays(D(a[0]), D(a[1]))) },
		"dates.calc.diff_weeks":       func(a [5]string) any { return vectors.Must(DiffWeeks(D(a[0]), D(a[1]))) },
		"dates.calc.diff_months":      func(a [5]string) any { return vectors.Must(DiffMonths(D(a[0]), D(a[1]))) },
		"dates.calc.diff_years":       func(a [5]string) any { return vectors.Must(DiffYears(D(a[0]), D(a[1]))) },
		"dates.calc.diff_ymd":         func(a [5]string) any { return vectors.Must(DiffYMD(D(a[0]), D(a[1]))) },
		"dates.calc.first_of_month":   func(a [5]string) any { return vectors.Must(FirstOfMonth(D(a[0]))) },
		"dates.calc.end_of_month":     func(a [5]string) any { return vectors.Must(EndOfMonth(D(a[0]))) },
		"dates.calc.days_in_month":    func(a [5]string) any { return vectors.Must(DaysInMonth(I(a[0]), I(a[1]))) },
		"dates.calc.is_leap_year":     func(a [5]string) any { return vectors.Must(IsLeapYear(I(a[0]))) },
		"dates.calc.day_of_year":      func(a [5]string) any { return vectors.Must(DayOfYear(D(a[0]))) },
		"dates.calc.add_year_month":   func(a [5]string) any { return vectors.Must(AddYearMonth(a[0], I(a[1]))) },
		"dates.calc.diff_year_month":  func(a [5]string) any { return vectors.Must(DiffYearMonth(a[0], a[1])) },
		"dates.calc.list_year_months": func(a [5]string) any { return vectors.Must(ListYearMonths(a[0], a[1])) },
		"dates.calc.week_start":       func(a [5]string) any { return vectors.Must(WeekStart(D(a[0]), I(a[1]))) },
		"dates.calc.week_end":         func(a [5]string) any { return vectors.Must(WeekEnd(D(a[0]), I(a[1]))) },
		"dates.calc.iso_week":         func(a [5]string) any { return vectors.Must(ISOWeek(D(a[0]))) },
		"dates.calc.iso_week_year":    func(a [5]string) any { return vectors.Must(ISOWeekYear(D(a[0]))) },
		"dates.calc.week_of_month":    func(a [5]string) any { return vectors.Must(WeekOfMonth(D(a[0]), I(a[1]))) },
		"dates.calc.fiscal_year":      func(a [5]string) any { return vectors.Must(FiscalYear(D(a[0]), I(a[1]))) },
		"dates.calc.fiscal_year_start": func(a [5]string) any {
			return vectors.Must(FiscalYearStart(I(a[0]), I(a[1])))
		},
		"dates.calc.fiscal_year_end": func(a [5]string) any { return vectors.Must(FiscalYearEnd(I(a[0]), I(a[1]))) },
		"dates.calc.fiscal_quarter":  func(a [5]string) any { return vectors.Must(FiscalQuarter(D(a[0]), I(a[1]))) },
		"dates.calc.quarter_start":   func(a [5]string) any { return vectors.Must(QuarterStart(D(a[0]), I(a[1]))) },
		"dates.calc.quarter_end":     func(a [5]string) any { return vectors.Must(QuarterEnd(D(a[0]), I(a[1]))) },
		"dates.calc.fiscal_half":     func(a [5]string) any { return vectors.Must(FiscalHalf(D(a[0]), I(a[1]))) },
		"dates.calc.overlaps": func(a [5]string) any {
			return vectors.Must(Overlaps(D(a[0]), D(a[1]), D(a[2]), D(a[3])))
		},
		"dates.calc.overlap_days": func(a [5]string) any {
			return vectors.Must(OverlapDays(D(a[0]), D(a[1]), D(a[2]), D(a[3])))
		},
		"dates.calc.list_days":        func(a [5]string) any { return vectors.Must(ListDays(D(a[0]), D(a[1]), I(a[2]))) },
		"dates.calc.is_valid_date":    func(a [5]string) any { return IsValidDate(a[0]) },
		"dates.wareki.era_of":         func(a [5]string) any { return vectors.Must(EraOf(D(a[0]))) },
		"dates.wareki.era_year":       func(a [5]string) any { return vectors.Must(EraYear(D(a[0]))) },
		"dates.wareki.eras":           func(a [5]string) any { return EraRows() },
		"dates.wareki.to_seireki":     func(a [5]string) any { return vectors.Must(ToSeireki(a[0], I(a[1]))) },
		"dates.wareki.year_from_code": func(a [5]string) any { return vectors.Must(YearFromCode(a[0], I(a[1]))) },
		"dates.wareki.from_code":      func(a [5]string) any { return vectors.Must(FromCode(a[0], I(a[1]))) },
		"dates.wareki.to_code":        func(a [5]string) any { return vectors.Must(ToCode(D(a[0]), I(a[1]))) },
		"dates.wareki.code_to_ymd":    func(a [5]string) any { return vectors.Must(CodeToYmd(a[0], I(a[1]))) },
		"dates.wareki.ymd_to_code":    func(a [5]string) any { return vectors.Must(YmdToCode(a[0], I(a[1]))) },
		"dates.wareki.format_with_rule": func(a [5]string) any {
			return vectors.Must(FormatWithRule(D(a[0]), I(a[1]), I(a[2])))
		},
		"dates.calc.eto_of_year":  func(a [5]string) any { return vectors.Must(EtoOfYear(I(a[0]))) },
		"dates.calc.eto_of_day":   func(a [5]string) any { return vectors.Must(EtoOfDay(D(a[0]))) },
		"dates.ages.school_grade": func(a [5]string) any { return vectors.Must(SchoolGrade(D(a[0]), D(a[1]))) },
	}
	if len(fns) != 53 {
		t.Fatalf("関数の数 %d（53 のはず）", len(fns))
	}
	n := vectors.RunFunctions(t, tables, fns, classify)
	if n < 3000 {
		t.Errorf("照合した行が少なすぎます: %d", n)
	}
	t.Logf("照合した行: %d", n)
}

func date(y, m, d int) time.Time { return time.Date(y, time.Month(m), d, 0, 0, 0, 0, time.UTC) }

func TestAPI(t *testing.T) {
	r, err := AddMonths(date(2026, 1, 31), 1, EndClamp)
	if err != nil || !r.Equal(date(2026, 2, 28)) {
		t.Errorf("AddMonths: %v %v", r, err)
	}
	r, _ = AddMonths(date(2026, 1, 31), 1, EndOverflow)
	if !r.Equal(date(2026, 3, 3)) {
		t.Errorf("AddMonths overflow: %v", r)
	}
	ymd, _ := DiffYMD(date(2026, 1, 31), date(2027, 3, 1))
	if len(ymd) != 3 || ymd[0] != 1 || ymd[1] != 1 || ymd[2] != 1 {
		t.Errorf("DiffYMD: %v", ymd)
	}
	// 時刻・タイムゾーンは見ない
	jst := time.FixedZone("JST", 9*3600)
	e, _ := EraOf(time.Date(2026, 12, 10, 23, 59, 0, 0, jst))
	if e != "令和" {
		t.Errorf("EraOf: %s", e)
	}
	_, err = AddDays(date(9999, 12, 31), 1)
	if dates.KindOf(err) != dates.KindRange {
		t.Errorf("RANGE のはず: %v", err)
	}
	_, err = NthWeekday(2026, 2, 5, 1)
	if dates.KindOf(err) != dates.KindInvalid {
		t.Errorf("INVALID のはず: %v", err)
	}
	l, err := ListDays(date(2026, 1, 1), date(2036, 1, 1), 127)
	if err != nil || len(l) != 3653 {
		t.Errorf("ListDays: %d %v", len(l), err)
	}
	if _, err = ListDays(date(2000, 1, 1), date(2020, 1, 1), 127); dates.KindOf(err) != dates.KindRange {
		t.Errorf("3,700 を超えると RANGE のはず: %v", err)
	}
}
