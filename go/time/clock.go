package hktime

import (
	"fmt"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	clockMax = 2879     // 時刻の上限（47:59 を 0:00 からの分で）
	addLimit = 10000000 // time.clock.add_minutes の分の絶対値の上限
)

// clockMinutes は HH:MM（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE。
func clockMinutes(text string) int {
	r := []rune(text)
	if len(r) != 5 || r[2] != ':' || !digits(string(r[:2])) || !digits(string(r[3:])) {
		panic(bz.Invalid("HH:MM の形ではありません", CodeClockFormat))
	}
	h, m := atoi(string(r[:2])), atoi(string(r[3:]))
	if m > 59 {
		panic(bz.Invalid("分は 00〜59 です", CodeMinuteOver59))
	}
	if h > 47 {
		panic(bz.RangeErr("時は 00〜47 です", CodeClockHourOutOfRange))
	}
	return h*60 + m
}

func formatClock(t int) string { return fmt.Sprintf("%02d:%02d", t/60, t%60) }

// partition は Python の str.partition（最初の sep で 3 つに分ける。無ければ s, "", ""）。
func partition(s, sep string) (string, string, string) {
	if i := strings.Index(s, sep); i >= 0 {
		return s[:i], sep, s[i+len(sep):]
	}
	return s, "", ""
}

// ClockParse は時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を HH:MM にする。
// 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
func ClockParse(text string) (r string, err error) {
	r, err = clockParseRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookClockParse, text)
	}
	return
}

// clockParseRaw は ClockParse の本体（エラーの文に「見る引数」を付ける前）。
func clockParseRaw(text string) (r string, err error) {
	defer bz.Catch(&err)
	s := readText(text)
	ampm := -1
	switch {
	case strings.HasPrefix(s, "午前"):
		ampm, s = 0, s[len("午前"):]
	case strings.HasPrefix(s, "午後"):
		ampm, s = 1, s[len("午後"):]
	}
	var hh, m int
	switch {
	case strings.Contains(s, ":"):
		h, _, mm := partition(s, ":")
		if !(len(h) >= 1 && len(h) <= 2 && digits(h) && len(mm) == 2 && digits(mm)) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		hh, m = atoi(h), atoi(mm)
	case strings.Contains(s, "時"):
		h, _, rest := partition(s, "時")
		if !(len(h) >= 1 && len(h) <= 2 && digits(h)) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		hh = atoi(h)
		switch {
		case rest == "":
			m = 0
		case rest == "半":
			m = 30
		case strings.HasSuffix(rest, "分") && len(rest)-len("分") >= 1 && len(rest)-len("分") <= 2 && digits(rest[:len(rest)-len("分")]):
			m = atoi(rest[:len(rest)-len("分")])
		default:
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
	case len(s) == 4 && digits(s) && ampm < 0:
		hh, m = atoi(s[:2]), atoi(s[2:])
	default:
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if m > 59 {
		panic(bz.Invalid("分は 00〜59 です", CodeMinuteOver59))
	}
	if ampm >= 0 {
		if hh > 11 {
			panic(bz.Invalid("午前・午後は 0〜11 時です", CodeBadAmpmHour))
		}
		hh += 12 * ampm
	} else if hh > 47 {
		panic(bz.RangeErr("時は 00〜47 です", CodeClockHourOutOfRange))
	}
	return formatClock(hh*60 + m), nil
}

// ClockFormat は時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）。
func ClockFormat(t string, style int) (r string, err error) {
	r, err = clockFormatRaw(t, style)
	if err != nil {
		err = comcodes.Look(err, lookClockFormat, t, style)
	}
	return
}

// clockFormatRaw は ClockFormat の本体（エラーの文に「見る引数」を付ける前）。
func clockFormatRaw(t string, style int) (r string, err error) {
	defer bz.Catch(&err)
	if style < 0 || style > 4 {
		panic(bz.Invalid("書き方の番号が不正です", comcodes.CodeBadEnum))
	}
	x := clockMinutes(t)
	h, m := x/60, x%60
	switch style {
	case 0:
		return fmt.Sprintf("%02d:%02d", h, m), nil
	case 1:
		return fmt.Sprintf("%d:%02d", h, m), nil
	case 2:
		return fmt.Sprintf("%d時%d分", h, m), nil
	case 3:
		switch m {
		case 0:
			return fmt.Sprintf("%d時", h), nil
		case 30:
			return fmt.Sprintf("%d時半", h), nil
		}
		return fmt.Sprintf("%d時%d分", h, m), nil
	}
	if h >= 24 {
		panic(bz.RangeErr("午前・午後は 24 時未満だけです", CodeAmpmNotAllowed))
	}
	p := "午前"
	if h >= 12 {
		p = "午後"
	}
	return fmt.Sprintf("%s%d時%d分", p, h%12, m), nil
}

// ClockToMinutes は時刻を 0:00 からの分にする（00:00〜47:59）。
func ClockToMinutes(t string) (r int, err error) {
	r, err = clockToMinutesRaw(t)
	if err != nil {
		err = comcodes.Look(err, lookClockToMinutes, t)
	}
	return
}

// clockToMinutesRaw は ClockToMinutes の本体（エラーの文に「見る引数」を付ける前）。
func clockToMinutesRaw(t string) (r int, err error) {
	defer bz.Catch(&err)
	return clockMinutes(t), nil
}

// ClockFromMinutes は 0:00 からの分（0〜2879）を時刻にする。外は !RANGE。
func ClockFromMinutes(minutes int64) (r string, err error) {
	r, err = clockFromMinutesRaw(minutes)
	if err != nil {
		err = comcodes.Look(err, lookClockFromMinutes, minutes)
	}
	return
}

// clockFromMinutesRaw は ClockFromMinutes の本体（エラーの文に「見る引数」を付ける前）。
func clockFromMinutesRaw(minutes int64) (r string, err error) {
	defer bz.Catch(&err)
	if minutes < 0 || minutes > clockMax {
		panic(bz.RangeErr("分は 0〜2879 です", CodeClockResultOutOfRange))
	}
	return formatClock(int(minutes)), nil
}

// ClockDiffMinutes は 2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす。
func ClockDiffMinutes(from, to string, overnight bool) (r int, err error) {
	r, err = clockDiffMinutesRaw(from, to, overnight)
	if err != nil {
		err = comcodes.Look(err, lookClockDiffMinutes, from, to, overnight)
	}
	return
}

// clockDiffMinutesRaw は ClockDiffMinutes の本体（エラーの文に「見る引数」を付ける前）。
func clockDiffMinutesRaw(from, to string, overnight bool) (r int, err error) {
	defer bz.Catch(&err)
	x, y := clockMinutes(from), clockMinutes(to)
	if y < x {
		if !overnight {
			panic(bz.Invalid("終了が開始より前です", CodeTimePeriodReversed))
		}
		return y + 1440 - x, nil
	}
	return y - x, nil
}

// ClockAddMinutes は時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE。
func ClockAddMinutes(t string, minutes int64) (r string, err error) {
	r, err = clockAddMinutesRaw(t, minutes)
	if err != nil {
		err = comcodes.Look(err, lookClockAddMinutes, t, minutes)
	}
	return
}

// clockAddMinutesRaw は ClockAddMinutes の本体（エラーの文に「見る引数」を付ける前）。
func clockAddMinutesRaw(t string, minutes int64) (r string, err error) {
	defer bz.Catch(&err)
	x := clockMinutes(t)
	if minutes > addLimit || minutes < -addLimit {
		panic(bz.RangeErr("分が大きすぎます", CodeAddMinutesTooLarge))
	}
	v := int64(x) + minutes
	if v < 0 || v > clockMax {
		panic(bz.RangeErr("結果が 00:00〜47:59 の外です", CodeClockResultOutOfRange))
	}
	return formatClock(int(v)), nil
}

// ClockOverlapMinutes は 2 つの時間帯の重なる分。開始が終了より後なら !INVALID。
func ClockOverlapMinutes(aFrom, aTo, bFrom, bTo string) (r int, err error) {
	r, err = clockOverlapMinutesRaw(aFrom, aTo, bFrom, bTo)
	if err != nil {
		err = comcodes.Look(err, lookClockOverlapMinutes, aFrom, aTo, bFrom, bTo)
	}
	return
}

// clockOverlapMinutesRaw は ClockOverlapMinutes の本体（エラーの文に「見る引数」を付ける前）。
func clockOverlapMinutesRaw(aFrom, aTo, bFrom, bTo string) (r int, err error) {
	defer bz.Catch(&err)
	x1, x2, y1, y2 := clockMinutes(aFrom), clockMinutes(aTo), clockMinutes(bFrom), clockMinutes(bTo)
	if x1 > x2 || y1 > y2 {
		panic(bz.Invalid("開始が終了より後です", CodeTimePeriodReversed))
	}
	lo, hi := x1, x2
	if y1 > lo {
		lo = y1
	}
	if y2 < hi {
		hi = y2
	}
	if hi-lo < 0 {
		return 0, nil
	}
	return hi - lo, nil
}

// ClockMax は時刻の上限（47:59 を 0:00 からの分で）。内部 API（kintai が使う）。
const ClockMax = clockMax

// DurMax は時間の上限（99999 時間 59 分）。内部 API。
const DurMax = durMax

// ClockMinutes は HH:MM → 0:00 からの分（内部 API。失敗は panic(error) で投げるので、呼ぶ側が bz.Catch で受ける）。
func ClockMinutes(text string) int { return clockMinutes(text) }

// FormatClock は 0:00 からの分 → HH:MM（内部 API）。
func FormatClock(t int) string { return formatClock(t) }
