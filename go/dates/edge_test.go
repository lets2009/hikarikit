package dates

import (
	"testing"
	"time"
)

func TestEdgeAdjustAndCalendar(t *testing.T) {
	if _, err := AdjustOfCode(9); KindOf(err) != KindInvalid {
		t.Error("AdjustOfCode")
	}
	c := NewBusinessCalendar(OffSat | OffSun)
	if _, err := c.Adjust(time.Date(2026, 1, 3, 0, 0, 0, 0, time.UTC), Adjust(99)); KindOf(err) != KindInvalid {
		t.Error("寄せ方")
	}
	if c.Flags() != OffSat|OffSun {
		t.Error("Flags")
	}
	// 休みが 366 日続く（会社の休みを 400 日並べる）と探索を打ち切る
	var days []time.Time
	start := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for i := 0; i < 400; i++ {
		days = append(days, start.AddDate(0, 0, i))
	}
	long := NewBusinessCalendar(0).WithClosedDays(days)
	if _, err := long.Adjust(start, AdjustFollowing); KindOf(err) != KindInvalid {
		t.Errorf("続きすぎ %v", err)
	}
	// 範囲の端で隣の営業日を探すと RANGE
	for _, mode := range []Adjust{AdjustFollowing, AdjustPreceding, AdjustModifiedFollowing, AdjustModifiedPreceding} {
		cal := NewBusinessCalendar(OffSat | OffSun)
		for _, d := range []time.Time{time.Date(1, 1, 1, 0, 0, 0, 0, time.UTC), time.Date(9999, 12, 31, 0, 0, 0, 0, time.UTC)} {
			cal.Adjust(d, mode)
		}
	}
	all := NewBusinessCalendar(OffSat | OffSun | OffHoliday)
	if d, err := all.FirstBusinessDayOfMonth(2026, 12); err != nil || d.Day() != 1 {
		t.Error("First", d, err)
	}
	if d, err := all.LastBusinessDayOfMonth(2026, 12); err != nil || d.Day() != 31 {
		t.Error("Last", d, err)
	}
	if _, err := all.NthBusinessDayOfMonth(0, 1, 1); KindOf(err) != KindRange {
		t.Error("年")
	}
	last := time.Date(9999, 12, 31, 0, 0, 0, 0, time.UTC)
	first := time.Date(1, 1, 1, 0, 0, 0, 0, time.UTC)
	edge := NewBusinessCalendar(0).WithClosedDays([]time.Time{last}).WithClosedDays([]time.Time{first})
	if _, err := edge.Adjust(last, AdjustModifiedFollowing); KindOf(err) != KindRange {
		t.Error("上端", err)
	}
	if _, err := edge.Adjust(first, AdjustModifiedPreceding); KindOf(err) != KindRange {
		t.Error("下端", err)
	}
}

func TestEdgeErrorsAndAges(t *testing.T) {
	if Kind(0).String() != "UNKNOWN" || KindRange.String() != "RANGE" {
		t.Error("Kind")
	}
	e := newErr(KindParse, "よめない", "").(*Error)
	if e.Error() != "よめない" || e.KindName() != "PARSE" {
		t.Error("Error")
	}
	if _, err := Age(time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC), time.Date(2025, 1, 1, 0, 0, 0, 0, time.UTC)); KindOf(err) != KindInvalid {
		t.Error("Age")
	}
	if KindOf(nil) != 0 {
		t.Error("KindOf")
	}
	if national(time.Date(1900, 1, 1, 0, 0, 0, 0, time.UTC)) != "" {
		t.Error("national 範囲外")
	}
}

func TestEdgeWareki(t *testing.T) {
	if _, err := FormatStyle(time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC), Style(99)); KindOf(err) != KindInvalid {
		t.Error("書式")
	}
	if _, err := ToDate(Era(99), 1, 1, 1); KindOf(err) != KindInvalid {
		t.Error("元号")
	}
	if _, err := EraOf(time.Date(1800, 1, 1, 0, 0, 0, 0, time.UTC)); err == nil {
		t.Error("EraOf")
	}
	if _, err := EraYear(time.Date(1800, 1, 1, 0, 0, 0, 0, time.UTC)); err == nil {
		t.Error("EraYear")
	}
	for _, s := range []string{"令和元年", "令和元年5月", "令和元年5月x", "R1.", "R1.5.", "R.5.1", "令和x年5月1日", "令和1年99999999999999999月1日", "令和1年x月1日", "令和1年5月x日", "令和1年5月1日x", "明治元年1月1日", "令和99999999999999999年1月1日", "R1.99999999999999999.1", "R1.1.99999999999999999"} {
		Parse(s)
	}
}
