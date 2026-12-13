package datescalc

import (
	"reflect"
	"testing"
	"time"
)

// 年が 1〜9999 の外の日付（time.Time では作れてしまう）は、どの関数でも RANGE で弾かれる。
func TestOutOfRangeDates(t *testing.T) {
	good := time.Date(2026, 1, 15, 0, 0, 0, 0, time.UTC)
	bad := time.Date(10000, 1, 15, 0, 0, 0, 0, time.UTC)
	fns := []any{
		Weekday, WeekdayName, IsWeekend, NextWeekday, PrevWeekday, AddDays, AddWeeks, AddMonths, AddYears, AddYMD,
		DiffDays, DiffWeeks, DiffMonths, DiffYears, DiffYMD, FirstOfMonth, EndOfMonth, DayOfYear, WeekStart, WeekEnd,
		ISOWeek, ISOWeekYear, WeekOfMonth, FiscalYear, FiscalQuarter, QuarterStart, QuarterEnd, FiscalHalf,
		Overlaps, OverlapDays, ListDays, EraOf, EraYear, EtoOfDay, SchoolGrade,
	}
	tt := reflect.TypeOf(good)
	for _, f := range fns {
		ft := reflect.TypeOf(f)
		for pos := 0; pos < ft.NumIn(); pos++ {
			if ft.In(pos) != tt {
				continue
			}
			args := make([]reflect.Value, ft.NumIn())
			for i := range args {
				switch ft.In(i).Kind() {
				case reflect.Int:
					args[i] = reflect.ValueOf(1)
				case reflect.Bool:
					args[i] = reflect.ValueOf(false)
				default:
					args[i] = reflect.ValueOf(good)
				}
			}
			args[pos] = reflect.ValueOf(bad)
			out := reflect.ValueOf(f).Call(args)
			last := out[len(out)-1]
			if last.IsNil() {
				t.Errorf("%v の引数 %d: 範囲外の日付がエラーにならない", ft, pos)
			}
		}
	}
}

// 大きすぎる整数（日数・月数など）は、どの関数でも弾かれるか、少なくとも落ちない。
func TestHugeIntegers(t *testing.T) {
	good := time.Date(2026, 1, 15, 0, 0, 0, 0, time.UTC)
	fns := []any{
		AddMonthsOrd, Weekday, NextWeekday, NthWeekday, AddDays, AddWeeks, AddMonths, AddYears, AddYMD,
		DaysInMonth, IsLeapYear, AddYearMonth, WeekStart, WeekOfMonth, FiscalYear, FiscalYearStart, FiscalYearEnd,
		QuarterStart, QuarterEnd, ListDays, EtoOfYear, DiffMonths, DiffYears, DiffYMD, FiscalQuarter, FiscalHalf,
	}
	for _, huge := range []int{1 << 60, -(1 << 60), 1 << 31, -(1 << 31), 100000, -100000} {
		for _, f := range fns {
			ft := reflect.TypeOf(f)
			for pos := 0; pos < ft.NumIn(); pos++ {
				if ft.In(pos).Kind() != reflect.Int {
					continue
				}
				args := make([]reflect.Value, ft.NumIn())
				for i := range args {
					switch ft.In(i).Kind() {
					case reflect.Int:
						args[i] = reflect.ValueOf(1)
					case reflect.Bool:
						args[i] = reflect.ValueOf(false)
					case reflect.String:
						args[i] = reflect.ValueOf("2026-01")
					default:
						args[i] = reflect.ValueOf(good)
					}
				}
				args[pos] = reflect.ValueOf(huge)
				reflect.ValueOf(f).Call(args)
			}
		}
	}
}

func TestListYearMonthsErrors(t *testing.T) {
	if _, err := ListYearMonths("x", "2026-01"); err == nil {
		t.Error("from")
	}
	if _, err := ListYearMonths("2026-01", "x"); err == nil {
		t.Error("to")
	}
	if _, err := ListYearMonths("0001-01", "9999-12"); err == nil {
		t.Error("多すぎ")
	}
	if _, err := DiffYearMonth("x", "2026-01"); err == nil {
		t.Error("diff")
	}
}

func TestCoreEdges(t *testing.T) {
	if IsDig("") || !IsDig("12") || IsDig("1a") {
		t.Error("IsDig")
	}
	if KindName(nil) != "" || KindName(RangeErr("x")) != "RANGE" {
		t.Error("KindName")
	}
	early := ToOrd(1800, 1, 1)
	if _, err := EraOfOrd(early); err == nil {
		t.Error("EraOfOrd")
	}
	if _, _, err := EraParts(early); err == nil {
		t.Error("EraParts")
	}
	if _, _, err := HolidayName(early); err == nil {
		t.Error("HolidayName 範囲外")
	}
	if _, err := OrdChecked(time.Date(0, 1, 1, 0, 0, 0, 0, time.UTC)); err == nil {
		t.Error("OrdChecked")
	}
}

// 祝日名の控え（2 回目は控えから返す・2 万件を超えたら作り直す）と、ToSeireki の大きすぎる年。
func TestHolidayCacheAndBigEra(t *testing.T) {
	n := ToOrd(2026, 1, 1)
	for i := 0; i < 2; i++ {
		name, ok, err := HolidayName(n)
		if err != nil || !ok || name != "元日" {
			t.Fatalf("元日: %q %v %v", name, ok, err)
		}
	}
	for k := ToOrd(1955, 1, 1); k < ToOrd(1955, 1, 1)+20100; k++ {
		if _, _, err := HolidayName(k); err != nil {
			t.Fatal(err)
		}
	}
	if name, ok, _ := HolidayName(n); !ok || name != "元日" {
		t.Error("控えの作り直しのあと")
	}
	// 大きすぎる年: 終わりのある元号は期間の外で INVALID、終わりの無い令和は RANGE（手本の Python と同じ。int 全体を受ける）
	for _, y := range []int{1000001, 2147483647} {
		if _, err := ToSeireki("平成", y); KindName(err) != "INVALID" {
			t.Errorf("平成 %d は INVALID: %v", y, err)
		}
		if _, err := ToSeireki("令和", y); KindName(err) != "RANGE" {
			t.Errorf("令和 %d は RANGE: %v", y, err)
		}
	}
}
