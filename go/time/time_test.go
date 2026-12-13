package hktime

import (
	"testing"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/internal/vectors"
)

var tables = []string{"time_clock.tsv", "time_duration.tsv", "time_datetime.tsv"}

var fns = map[string]vectors.WFn{
	"time.clock.parse":      {Types: "string", Ret: "string", Call: func(a vectors.Args) (any, error) { return ClockParse(a.S(0)) }},
	"time.clock.format":     {Types: "string enum", Ret: "string", Call: func(a vectors.Args) (any, error) { return ClockFormat(a.S(0), a.I(1)) }},
	"time.clock.to_minutes": {Types: "string", Ret: "int", Call: func(a vectors.Args) (any, error) { return ClockToMinutes(a.S(0)) }},
	"time.clock.from_minutes": {Types: "long", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return ClockFromMinutes(a.L(0))
	}},
	"time.clock.diff_minutes": {Types: "string string bool", Ret: "int", Call: func(a vectors.Args) (any, error) {
		return ClockDiffMinutes(a.S(0), a.S(1), a.B(2))
	}},
	"time.clock.add_minutes": {Types: "string long", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return ClockAddMinutes(a.S(0), a.L(1))
	}},
	"time.clock.overlap_minutes": {Types: "string string string string", Ret: "int", Call: func(a vectors.Args) (any, error) {
		return ClockOverlapMinutes(a.S(0), a.S(1), a.S(2), a.S(3))
	}},
	"time.duration.parse": {Types: "string", Ret: "int", Call: func(a vectors.Args) (any, error) { return DurationParse(a.S(0)) }},
	"time.duration.format": {Types: "long enum", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return DurationFormat(a.L(0), a.I(1))
	}},
	"time.duration.to_decimal": {Types: "long int enum", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return DurationToDecimal(a.L(0), a.I(1), a.I(2))
	}},
	"time.duration.from_decimal": {Types: "string enum", Ret: "int", Call: func(a vectors.Args) (any, error) {
		return DurationFromDecimal(a.S(0), a.I(1))
	}},
	"time.duration.hms_to_seconds": {Types: "string", Ret: "int", Call: func(a vectors.Args) (any, error) {
		return DurationHmsToSeconds(a.S(0))
	}},
	"time.duration.seconds_to_hms": {Types: "long", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return DurationSecondsToHms(a.L(0))
	}},
	"time.duration.round_minutes": {Types: "long int enum", Ret: "long", Call: func(a vectors.Args) (any, error) {
		return DurationRoundMinutes(a.L(0), a.I(1), a.I(2))
	}},
	"time.datetime.add_minutes": {Types: "string long", Ret: "string", Call: func(a vectors.Args) (any, error) {
		return DatetimeAddMinutes(a.S(0), a.L(1))
	}},
	"time.datetime.diff_minutes": {Types: "string string", Ret: "long", Call: func(a vectors.Args) (any, error) {
		return DatetimeDiffMinutes(a.S(0), a.S(1))
	}},
}

func TestVectors(t *testing.T) {
	if len(fns) != 16 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}

func TestAPI(t *testing.T) {
	if v, err := ClockParse("午後3時30分"); err != nil || v != "15:30" {
		t.Error(v, err)
	}
	if v, _ := ClockParse("２５：３０"); v != "25:30" {
		t.Error(v)
	}
	if v, _ := ClockFormat("13:30", 3); v != "13時半" {
		t.Error(v)
	}
	if v, _ := ClockDiffMinutes("22:00", "06:00", true); v != 480 {
		t.Error(v)
	}
	if v, _ := DurationParse("7.75時間"); v != 465 {
		t.Error(v)
	}
	if v, _ := DurationToDecimal(465, 2, 0); v != "7.75" {
		t.Error(v)
	}
	if v, _ := DatetimeAddMinutes("2026-12-31 23:30", 45); v != "2027-01-01 00:15" {
		t.Error(v)
	}
	for _, c := range []struct {
		f    func() error
		want bizcore.Kind
	}{
		{func() error { _, e := ClockParse("abc"); return e }, bizcore.KindParse},
		{func() error { _, e := ClockParse("09:60"); return e }, bizcore.KindInvalid},
		{func() error { _, e := ClockParse("48:00"); return e }, bizcore.KindRange},
		{func() error { _, e := ClockFormat("09:05", 9); return e }, bizcore.KindInvalid},
	} {
		if k := bizcore.KindOf(c.f()); k != c.want {
			t.Errorf("種類 %v want %v", k, c.want)
		}
	}
}
