package hktime

import (
	"fmt"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	durMax = 5999999           // 時間の上限（99999 時間 59 分）
	secMax = (durMax+1)*60 - 1 // 秒の上限
)

func durationMinutes(text string) int {
	s := readText(text)
	if strings.Contains(s, ":") {
		h, _, mm := partition(s, ":")
		if !(len(h) >= 1 && len(h) <= 5 && digits(h) && len(mm) == 2 && digits(mm)) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		if atoi(mm) > 59 {
			panic(bz.Invalid("分は 00〜59 です", CodeMinuteOver59))
		}
		return atoi(h)*60 + atoi(mm)
	}
	if strings.Contains(s, "時間") {
		hp, _, rest := partition(s, "時間")
		if strings.Contains(hp, ".") {
			ip, _, fp := partition(hp, ".")
			if rest != "" || !digits(ip) || len(ip) > 5 || !digits(fp) {
				panic(bz.ParseErr("読み取れません", CodeUnreadable))
			}
			if len(fp) > 4 {
				panic(bz.Invalid("小数点以下は 4 桁までです", bizcore.CodeTooManyDecimals))
			}
			d := 1
			for range fp {
				d *= 10
			}
			num := (atoi(ip)*d + atoi(fp)) * 60
			if num%d != 0 {
				panic(bz.Invalid("分で割り切れません（丸めるなら from_decimal）", CodeNotWholeMinute))
			}
			return num / d
		}
		if !(digits(hp) && len(hp) <= 5) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		h := atoi(hp)
		switch {
		case rest == "":
			return h * 60
		case rest == "半":
			return h*60 + 30
		case strings.HasSuffix(rest, "分"):
			body := rest[:len(rest)-len("分")]
			if len(body) >= 1 && len(body) <= 2 && digits(body) {
				m := atoi(body)
				if m > 59 {
					panic(bz.Invalid("分は 0〜59 です", CodeMinuteOver59))
				}
				return h*60 + m
			}
		}
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if strings.HasSuffix(s, "分") {
		body := s[:len(s)-len("分")]
		if len(body) >= 1 && len(body) <= 7 && digits(body) {
			v := atoi(body)
			if v > durMax {
				panic(bz.RangeErr("時間が大きすぎます", CodeDurationOutOfRange))
			}
			return v
		}
	}
	panic(bz.ParseErr("読み取れません", CodeUnreadable))
}

// DurationParse は時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
// 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
func DurationParse(text string) (r int, err error) {
	r, err = durationParseRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookDurationParse, text)
	}
	return
}

// durationParseRaw は DurationParse の本体（エラーの文に「見る引数」を付ける前）。
func durationParseRaw(text string) (r int, err error) {
	defer bz.Catch(&err)
	return durationMinutes(text), nil // 99999 時間 59 分を超える値は durationMinutes が !RANGE にする
}

// DurationFormat は分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分。
func DurationFormat(minutes int64, style int) (r string, err error) {
	r, err = durationFormatRaw(minutes, style)
	if err != nil {
		err = comcodes.Look(err, lookDurationFormat, minutes, style)
	}
	return
}

// durationFormatRaw は DurationFormat の本体（エラーの文に「見る引数」を付ける前）。
func durationFormatRaw(minutes int64, style int) (r string, err error) {
	defer bz.Catch(&err)
	if style < 0 || style > 3 {
		panic(bz.Invalid("書き方の番号が不正です", comcodes.CodeBadEnum))
	}
	if minutes < 0 || minutes > durMax {
		panic(bz.RangeErr("分は 0〜5999999 です", CodeDurationOutOfRange))
	}
	h, m := minutes/60, minutes%60
	switch style {
	case 0:
		return fmt.Sprintf("%d:%02d", h, m), nil
	case 1:
		return fmt.Sprintf("%02d:%02d", h, m), nil
	case 2:
		return fmt.Sprintf("%d時間%d分", h, m), nil
	}
	if h == 0 {
		return fmt.Sprintf("%d分", m), nil
	}
	if m == 0 {
		return fmt.Sprintf("%d時間", h), nil
	}
	return fmt.Sprintf("%d時間%d分", h, m), nil
}

// DurationToDecimal は分を小数の時間にする（例: 465 分 → 7.75）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）。
func DurationToDecimal(minutes int64, digitsN int, mode int) (r string, err error) {
	r, err = durationToDecimalRaw(minutes, digitsN, mode)
	if err != nil {
		err = comcodes.Look(err, lookDurationToDecimal, minutes, digitsN, mode)
	}
	return
}

// durationToDecimalRaw は DurationToDecimal の本体（エラーの文に「見る引数」を付ける前）。
func durationToDecimalRaw(minutes int64, digitsN int, mode int) (r string, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(mode)
	if digitsN < 0 || digitsN > 4 {
		panic(bz.Invalid("桁数は 0〜4 です", CodeBadDecimalDigits))
	}
	if minutes < 0 || minutes > durMax {
		panic(bz.RangeErr("分は 0〜5999999 です", CodeDurationOutOfRange))
	}
	d := int64(1)
	for i := 0; i < digitsN; i++ {
		d *= 10
	}
	v := bz.RoundDiv(minutes*d, 60, mode)
	if digitsN == 0 {
		return fmt.Sprintf("%d", v), nil
	}
	return fmt.Sprintf("%d.%0*d", v/d, digitsN, v%d), nil
}

// DurationFromDecimal は小数の時間（7.75。全角数字も読む）を分にする。小数点以下は 4 桁まで。
func DurationFromDecimal(text string, mode int) (r int, err error) {
	r, err = durationFromDecimalRaw(text, mode)
	if err != nil {
		err = comcodes.Look(err, lookDurationFromDecimal, text, mode)
	}
	return
}

// durationFromDecimalRaw は DurationFromDecimal の本体（エラーの文に「見る引数」を付ける前）。
func durationFromDecimalRaw(text string, mode int) (r int, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(mode)
	s := readText(text)
	ip, dot, fp := partition(s, ".")
	if !digits(ip) || (dot != "" && !digits(fp)) {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if len(fp) > 4 {
		panic(bz.Invalid("小数点以下は 4 桁までです", bizcore.CodeTooManyDecimals))
	}
	if len(ip) > 5 {
		panic(bz.RangeErr("時間が大きすぎます", CodeDurationOutOfRange))
	}
	d := int64(1)
	for range fp {
		d *= 10
	}
	f := int64(0)
	if dot != "" {
		f = int64(atoi(fp))
	}
	return int(bz.RoundDiv((int64(atoi(ip))*d+f)*60, d, mode)), nil
}

// DurationHmsToSeconds は H:MM:SS を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID。
func DurationHmsToSeconds(text string) (r int, err error) {
	r, err = durationHmsToSecondsRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookDurationHmsToSeconds, text)
	}
	return
}

// durationHmsToSecondsRaw は DurationHmsToSeconds の本体（エラーの文に「見る引数」を付ける前）。
func durationHmsToSecondsRaw(text string) (r int, err error) {
	defer bz.Catch(&err)
	s := readText(text)
	parts := strings.Split(s, ":")
	if len(parts) != 3 {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	h, m, sec := parts[0], parts[1], parts[2]
	if !(len(h) >= 1 && len(h) <= 5 && digits(h) && len(m) == 2 && digits(m) && len(sec) == 2 && digits(sec)) {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if atoi(m) > 59 || atoi(sec) > 59 {
		panic(bz.Invalid("分・秒は 00〜59 です", CodeMinuteOver59))
	}
	return atoi(h)*3600 + atoi(m)*60 + atoi(sec), nil
}

// DurationSecondsToHms は秒を H:MM:SS にする。0〜359,999,999 秒の外は !RANGE。
func DurationSecondsToHms(seconds int64) (r string, err error) {
	r, err = durationSecondsToHmsRaw(seconds)
	if err != nil {
		err = comcodes.Look(err, lookDurationSecondsToHms, seconds)
	}
	return
}

// durationSecondsToHmsRaw は DurationSecondsToHms の本体（エラーの文に「見る引数」を付ける前）。
func durationSecondsToHmsRaw(seconds int64) (r string, err error) {
	defer bz.Catch(&err)
	if seconds < 0 || seconds > secMax {
		panic(bz.RangeErr("秒は 0〜359999999 です", CodeDurationOutOfRange))
	}
	return fmt.Sprintf("%d:%02d:%02d", seconds/3600, seconds/60%60, seconds%60), nil
}

// DurationRoundMinutes は分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）。
func DurationRoundMinutes(minutes int64, unit int, mode int) (r int64, err error) {
	r, err = durationRoundMinutesRaw(minutes, unit, mode)
	if err != nil {
		err = comcodes.Look(err, lookDurationRoundMinutes, minutes, unit, mode)
	}
	return
}

// durationRoundMinutesRaw は DurationRoundMinutes の本体（エラーの文に「見る引数」を付ける前）。
func durationRoundMinutesRaw(minutes int64, unit int, mode int) (r int64, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(mode)
	if unit < 1 || unit > 1440 {
		panic(bz.Invalid("単位は 1〜1440 分です", CodeBadRoundUnit))
	}
	if minutes < 0 || minutes > durMax {
		panic(bz.RangeErr("分は 0〜5999999 です", CodeDurationOutOfRange))
	}
	return bz.RoundDiv(minutes, int64(unit), mode) * int64(unit), nil
}
