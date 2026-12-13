//go:build hikarikitrunner

package main

import (
	t "mileage-techno.com/hikarikit/time"
)

// 時刻モジュール（time）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("time.clock.parse", "string", "string", func(a args) (any, error) { return t.ClockParse(a.s(0)) })
	addX("time.clock.format", "string enum", "string", func(a args) (any, error) { return t.ClockFormat(a.s(0), a.i(1)) })
	addX("time.clock.to_minutes", "string", "int", func(a args) (any, error) { return t.ClockToMinutes(a.s(0)) })
	addX("time.clock.from_minutes", "long", "string", func(a args) (any, error) { return t.ClockFromMinutes(a.l(0)) })
	addX("time.clock.diff_minutes", "string string bool", "int", func(a args) (any, error) {
		return t.ClockDiffMinutes(a.s(0), a.s(1), a.b(2))
	})
	addX("time.clock.add_minutes", "string long", "string", func(a args) (any, error) { return t.ClockAddMinutes(a.s(0), a.l(1)) })
	addX("time.clock.overlap_minutes", "string string string string", "int", func(a args) (any, error) {
		return t.ClockOverlapMinutes(a.s(0), a.s(1), a.s(2), a.s(3))
	})
	addX("time.duration.parse", "string", "int", func(a args) (any, error) { return t.DurationParse(a.s(0)) })
	addX("time.duration.format", "long enum", "string", func(a args) (any, error) { return t.DurationFormat(a.l(0), a.i(1)) })
	addX("time.duration.to_decimal", "long int enum", "string", func(a args) (any, error) {
		return t.DurationToDecimal(a.l(0), a.i(1), a.i(2))
	})
	addX("time.duration.from_decimal", "string enum", "int", func(a args) (any, error) {
		return t.DurationFromDecimal(a.s(0), a.i(1))
	})
	addX("time.duration.hms_to_seconds", "string", "int", func(a args) (any, error) { return t.DurationHmsToSeconds(a.s(0)) })
	addX("time.duration.seconds_to_hms", "long", "string", func(a args) (any, error) { return t.DurationSecondsToHms(a.l(0)) })
	addX("time.duration.round_minutes", "long int enum", "long", func(a args) (any, error) {
		return t.DurationRoundMinutes(a.l(0), a.i(1), a.i(2))
	})
	addX("time.datetime.add_minutes", "string long", "string", func(a args) (any, error) {
		return t.DatetimeAddMinutes(a.s(0), a.l(1))
	})
	addX("time.datetime.diff_minutes", "string string", "long", func(a args) (any, error) {
		return t.DatetimeDiffMinutes(a.s(0), a.s(1))
	})
}
