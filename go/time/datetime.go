package hktime

import (
	"fmt"

	"mileage-techno.com/hikarikit/bizcore/bz"
	dc "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const dtAddLimit = int64(10000000000) // time.datetime.add_minutes の分の絶対値の上限

// parseDT は YYYY-MM-DD HH:MM（時は 00〜23）→ 0001-01-01 00:00 からの分。形の誤りは !INVALID。
func parseDT(s string) int64 {
	r := []rune(s)
	if len(r) != 16 || r[10] != ' ' || r[13] != ':' || !digits(string(r[11:13])) || !digits(string(r[14:])) {
		panic(bz.Invalid("YYYY-MM-DD HH:MM の形ではありません", CodeDatetimeFormat))
	}
	n := bz.Must(dc.ParseISO(string(r[:10])))
	h, m := atoi(string(r[11:13])), atoi(string(r[14:]))
	if h > 23 || m > 59 {
		panic(bz.Invalid("時刻が不正です", CodeBadDatetimeTime))
	}
	return int64(n)*1440 + int64(h)*60 + int64(m)
}

// DatetimeAddMinutes は日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE。
func DatetimeAddMinutes(text string, minutes int64) (r string, err error) {
	r, err = datetimeAddMinutesRaw(text, minutes)
	if err != nil {
		err = comcodes.Look(err, lookDatetimeAddMinutes, text, minutes)
	}
	return
}

// datetimeAddMinutesRaw は DatetimeAddMinutes の本体（エラーの文に「見る引数」を付ける前）。
func datetimeAddMinutesRaw(text string, minutes int64) (r string, err error) {
	defer bz.Catch(&err)
	t := parseDT(text)
	if minutes > dtAddLimit || minutes < -dtAddLimit {
		panic(bz.RangeErr("分が大きすぎます", CodeAddMinutesTooLarge))
	}
	t += minutes
	n, hm := bz.FloorDiv(t, 1440), bz.FloorMod(t, 1440)
	if n < dc.MinOrd || n > dc.MaxOrd {
		panic(bz.RangeErr("日時が範囲の外です", CodeDatetimeOutOfRange))
	}
	return fmt.Sprintf("%s %02d:%02d", dc.FmtDate(int(n)), hm/60, hm%60), nil
}

// DatetimeDiffMinutes は 2 つの日時の間の分（終了 − 開始。終了が前なら負）。
func DatetimeDiffMinutes(from, to string) (r int64, err error) {
	r, err = datetimeDiffMinutesRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookDatetimeDiffMinutes, from, to)
	}
	return
}

// datetimeDiffMinutesRaw は DatetimeDiffMinutes の本体（エラーの文に「見る引数」を付ける前）。
func datetimeDiffMinutesRaw(from, to string) (r int64, err error) {
	defer bz.Catch(&err)
	a := parseDT(from)
	b := parseDT(to)
	return b - a, nil
}
