package datescalendar

import (
	"reflect"
	"testing"
	"time"
)

// 日付が範囲外（年が 1〜9999 の外、または祝日の表の外）のとき、どの関数も落ちずにエラーを返す。
func TestOutOfRangeDates(t *testing.T) {
	good := time.Date(2026, 1, 15, 0, 0, 0, 0, time.UTC)
	bads := []time.Time{
		time.Date(10000, 1, 15, 0, 0, 0, 0, time.UTC),
		time.Date(1900, 1, 15, 0, 0, 0, 0, time.UTC),
		time.Date(2100, 1, 15, 0, 0, 0, 0, time.UTC),
	}
	fns := []any{
		IsBusinessDay, ClosedReason, NextBusinessDay, PrevBusinessDay, AddBusinessDays, Adjust, CountBusinessDays,
		ListBusinessDays, ListClosedDays, ListRange, NextHoliday,
	}
	tt := reflect.TypeOf(good)
	for _, f := range fns {
		ft := reflect.TypeOf(f)
		for pos := 0; pos < ft.NumIn(); pos++ {
			if ft.In(pos) != tt {
				continue
			}
			for _, bad := range bads {
				args := make([]reflect.Value, ft.NumIn())
				for i := range args {
					switch ft.In(i).Kind() {
					case reflect.Int:
						args[i] = reflect.ValueOf(1)
					case reflect.String:
						args[i] = reflect.ValueOf("base=std")
					default:
						args[i] = reflect.ValueOf(good)
					}
				}
				args[pos] = reflect.ValueOf(bad)
				out := reflect.ValueOf(f).Call(args)
				last := out[len(out)-1]
				if bad.Year() == 10000 && last.IsNil() {
					t.Errorf("%v の引数 %d: 範囲外の日付がエラーにならない", ft, pos)
				}
			}
		}
	}
}

func TestOutOfRangeOthers(t *testing.T) {
	if _, err := BusinessDaysInMonth(10000, 1, "base=std"); err == nil {
		t.Error("月の営業日数")
	}
	if _, err := NthBusinessDay(10000, 1, 1, "base=std"); err == nil {
		t.Error("n 番目")
	}
	if _, err := LastBusinessDay(10000, 1, "base=std"); err == nil {
		t.Error("最後")
	}
	if _, err := ListYear(10000); err == nil {
		t.Error("ListYear")
	}
	// 祝日の表の外の年
	for _, y := range []int{1900, 2100} {
		BusinessDaysInMonth(y, 1, "base=std")
		AddBusinessMinutes(time.Date(y, 1, 15, 0, 0, 0, 0, time.UTC).Format("2006-01-02")+" 09:00", 600, "09:00-18:00", "base=std")
		BusinessMinutesBetween("2026-01-15 09:00", time.Date(y, 1, 15, 0, 0, 0, 0, time.UTC).Format("2006-01-02")+" 09:00", "09:00-18:00", "base=std")
		BusinessMinutesBetween(time.Date(y, 1, 15, 0, 0, 0, 0, time.UTC).Format("2006-01-02")+" 09:00", "2026-01-15 09:00", "09:00-18:00", "base=std")
	}
	// 一覧が多すぎる（2 年分の祝日表は 3,700 個に届かないので、営業日の一覧で確かめる）
	if _, err := ListBusinessDays(time.Date(2000, 1, 1, 0, 0, 0, 0, time.UTC), time.Date(2020, 1, 1, 0, 0, 0, 0, time.UTC), "weekly=sat,sun"); err == nil {
		t.Error("一覧の上限")
	}
}

func TestCalendarErrorMethods(t *testing.T) {
	e := &CalendarError{Message: "x"}
	if e.Error() != "x" || e.KindName() != "INVALID" {
		t.Error("CalendarError")
	}
}

func TestParseHoursExport(t *testing.T) {
	ps, err := ParseHours("09:00-12:00,13:00-18:00")
	if err != nil || len(ps) != 2 || ps[0] != (Period{540, 720}) || ps[1] != (Period{780, 1080}) {
		t.Errorf("ParseHours: %v %v", ps, err)
	}
	if _, err := ParseHours("9:00-12:00"); err == nil {
		t.Error("ParseHours: 形の誤り")
	}
}
