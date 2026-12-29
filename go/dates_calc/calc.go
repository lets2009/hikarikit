package datescalc

import (
	"fmt"
	"strconv"
	"strings"
	"time"

	"mileage-techno.com/hikarikit/dates"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// 曜日の番号の付け方（Weekday の style）。
const (
	WeekdayISO  = 0 // 1=月 … 7=日
	WeekdaySun0 = 1 // 0=日 … 6=土
)

// 曜日の名前の書式（WeekdayName の style）。
const (
	NameShort = 0 // 月
	NameLong  = 1 // 月曜日
	NameEn3   = 2 // Mon
	NameEn    = 3 // Monday
)

// 月末の扱い（AddMonths・AddYMD の endMode）。
const (
	EndClamp    = 0 // 丸める（1/31+1か月→2/28）
	EndOverflow = 1 // あふれる（1/31+1か月→3/3）
	EndKeep     = 2 // 月末を保つ（2/28+1か月→3/31）
)

// 2/29 の扱い（AddYears の leapMode）。
const (
	LeapFeb28 = 0
	LeapMar1  = 1
)

// 週の始まり。
const (
	WeekMon = 0
	WeekSun = 1
)

const (
	stems    = "甲乙丙丁戊己庚辛壬癸"
	branches = "子丑寅卯辰巳午未申酉戌亥"
)

// ord は time.Time → 通日。年が 1〜9999 の外なら RANGE。
func ord(t time.Time) (int, error) {
	y := t.Year()
	if y < 1 || y > 9999 {
		return 0, RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
	}
	return OrdOf(t), nil
}

func ord2(a, b time.Time) (int, int, error) {
	x, err := ord(a)
	if err != nil {
		return 0, 0, err
	}
	y, err := ord(b)
	return x, y, err
}

// AddMonthsOrd は通日に k か月を足す（mode は月末の扱い 0・1・2。外は INVALID）。部品として公開。
func AddMonthsOrd(n, k, mode int) (int, error) {
	if mode < 0 || mode > 2 {
		return 0, InvalidErr("月末の扱いは 0・1・2 です", comcodes.CodeBadEnum)
	}
	if err := bigGuard(guardMonths, dates.CodeDateOutOfRange, k); err != nil {
		return 0, err
	}
	y, m, d := FromOrd(n)
	y2, m2, err := YmAdd(y, m, k)
	if err != nil {
		return 0, err
	}
	dm := Dim(y2, m2)
	if mode == 1 && d > dm {
		return ToOrd(y2, m2, dm) + (d - dm), nil
	}
	if mode == 2 && d == Dim(y, m) {
		return ToOrd(y2, m2, dm), nil
	}
	if d > dm {
		d = dm
	}
	return ToOrd(y2, m2, d), nil
}

// diffMonths は a から b までの満月数（b < a なら負）。
func diffMonths(a, b int) int {
	if b < a {
		return -diffMonths(b, a)
	}
	fy, fm, _ := FromOrd(a)
	ty, tm, _ := FromOrd(b)
	m0 := (ty*12 + tm) - (fy*12 + fm)
	// a から m0 か月後は b と同じ年月なので範囲の外にならず、誤りは起こらない。
	x, _ := AddMonthsOrd(a, m0, 0)
	if x <= b {
		return m0
	}
	return m0 - 1
}

func weekOffset(n, start int) (int, error) {
	switch start {
	case 0:
		return IsoWd(n) - 1, nil
	case 1:
		return IsoWd(n) % 7, nil
	}
	return 0, InvalidErr("週の始まりは 0（月曜）か 1（日曜）です", comcodes.CodeBadEnum)
}

func needStart(sm int) error {
	if sm < 1 || sm > 12 {
		return InvalidErr("年度の始まりの月は 1〜12 です", CodeBadFiscalStartMonth)
	}
	return nil
}

func fiscalK(n, sm int) (int, int, int) {
	y, m, _ := FromOrd(n)
	return y, m, FloorMod(m-sm, 12)
}

func eraByName(tok string) (int, bool) {
	rs := []rune(tok)
	for i, e := range Eras {
		if tok == e.Name || tok == e.Short {
			return i, true
		}
		if len(rs) == 1 && rs[0] < 128 {
			u := strings.ToUpper(tok)
			if u == e.Abbr && u[0] >= 'A' && u[0] <= 'Z' {
				return i, true
			}
		}
	}
	return 0, false
}

func dateRes(n int) (time.Time, error) { return DateOf(n) }

// Weekday は曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土。
func Weekday(date time.Time, style int) (int, error) {
	r0, err := weekdayRaw(date, style)
	if err != nil {
		err = comcodes.Look(err, lookCalcWeekday, date, style)
	}
	return r0, err
}

// weekdayRaw は Weekday の本体（エラーの文に「見る引数」を付ける前）。
func weekdayRaw(date time.Time, style int) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	w := IsoWd(n)
	switch style {
	case 0:
		return w, nil
	case 1:
		return w % 7, nil
	}
	return 0, InvalidErr("style は 0 か 1 です", comcodes.CodeBadEnum)
}

// WeekdayName は曜日の名前。style 0 「月」・1 「月曜日」・2 「Mon」・3 「Monday」。
func WeekdayName(date time.Time, style int) (string, error) {
	r0, err := weekdayNameRaw(date, style)
	if err != nil {
		err = comcodes.Look(err, lookCalcWeekdayName, date, style)
	}
	return r0, err
}

// weekdayNameRaw は WeekdayName の本体（エラーの文に「見る引数」を付ける前）。
func weekdayNameRaw(date time.Time, style int) (string, error) {
	n, err := ord(date)
	if err != nil {
		return "", err
	}
	w := IsoWd(n) - 1
	switch style {
	case 0:
		return WdKanjiAt(w), nil
	case 1:
		return WdKanjiAt(w) + "曜日", nil
	case 2:
		return WdEn3[w], nil
	case 3:
		return WdEn[w], nil
	}
	return "", InvalidErr("style は 0〜3 です", comcodes.CodeBadEnum)
}

// IsWeekend は土曜か日曜か。
func IsWeekend(date time.Time) (bool, error) {
	r0, err := isWeekendRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcIsWeekend, date)
	}
	return r0, err
}

// isWeekendRaw は IsWeekend の本体（エラーの文に「見る引数」を付ける前）。
func isWeekendRaw(date time.Time) (bool, error) {
	n, err := ord(date)
	if err != nil {
		return false, err
	}
	return IsoWd(n) >= 6, nil
}

// NextWeekday はその日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める。
func NextWeekday(date time.Time, weekday int, include bool) (time.Time, error) {
	r0, err := nextWeekdayRaw(date, weekday, include)
	if err != nil {
		err = comcodes.Look(err, lookCalcNextWeekday, date, weekday, include)
	}
	return r0, err
}

// nextWeekdayRaw は NextWeekday の本体（エラーの文に「見る引数」を付ける前）。
func nextWeekdayRaw(date time.Time, weekday int, include bool) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if weekday < 1 || weekday > 7 {
		return time.Time{}, InvalidErr("曜日は 1〜7 です", comcodes.CodeBadEnum)
	}
	delta := FloorMod(weekday-IsoWd(n), 7)
	if delta == 0 && !include {
		delta = 7
	}
	return dateRes(n + delta)
}

// PrevWeekday はその日より前の最初の ○曜日。include なら当日も含める。
func PrevWeekday(date time.Time, weekday int, include bool) (time.Time, error) {
	r0, err := prevWeekdayRaw(date, weekday, include)
	if err != nil {
		err = comcodes.Look(err, lookCalcPrevWeekday, date, weekday, include)
	}
	return r0, err
}

// prevWeekdayRaw は PrevWeekday の本体（エラーの文に「見る引数」を付ける前）。
func prevWeekdayRaw(date time.Time, weekday int, include bool) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if weekday < 1 || weekday > 7 {
		return time.Time{}, InvalidErr("曜日は 1〜7 です", comcodes.CodeBadEnum)
	}
	delta := FloorMod(IsoWd(n)-weekday, 7)
	if delta == 0 && !include {
		delta = 7
	}
	return dateRes(n - delta)
}

// NthWeekday は第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ INVALID。
func NthWeekday(year, month, n, weekday int) (time.Time, error) {
	r0, err := nthWeekdayRaw(year, month, n, weekday)
	if err != nil {
		err = comcodes.Look(err, lookCalcNthWeekday, year, month, n, weekday)
	}
	return r0, err
}

// nthWeekdayRaw は NthWeekday の本体（エラーの文に「見る引数」を付ける前）。
func nthWeekdayRaw(year, month, n, weekday int) (time.Time, error) {
	if err := NeedMonth(month); err != nil {
		return time.Time{}, err
	}
	if weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5 {
		return time.Time{}, InvalidErr("n か曜日が範囲外です", CodeBadNthOrWeekday)
	}
	if err := NeedYear(year); err != nil {
		return time.Time{}, err
	}
	first := ToOrd(year, month, 1)
	dm := Dim(year, month)
	var day int
	if n > 0 {
		day = 1 + FloorMod(weekday-IsoWd(first), 7) + 7*(n-1)
	} else {
		day = dm - FloorMod(IsoWd(first+dm-1)-weekday, 7) - 7*(-n-1)
	}
	if day < 1 || day > dm {
		return time.Time{}, InvalidErr("その月に該当の日がありません", CodeNoSuchWeekdayInMonth)
	}
	return dateRes(first + day - 1)
}

// AddDays は n 日後。
func AddDays(date time.Time, n int) (time.Time, error) {
	r0, err := addDaysRaw(date, n)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddDays, date, n)
	}
	return r0, err
}

// addDaysRaw は AddDays の本体（エラーの文に「見る引数」を付ける前）。
func addDaysRaw(date time.Time, n int) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if err := bigGuard(guardDays, dates.CodeDateOutOfRange, n); err != nil {
		return time.Time{}, err
	}
	return dateRes(o + n)
}

// AddWeeks は n 週後。
func AddWeeks(date time.Time, n int) (time.Time, error) {
	r0, err := addWeeksRaw(date, n)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddWeeks, date, n)
	}
	return r0, err
}

// addWeeksRaw は AddWeeks の本体（エラーの文に「見る引数」を付ける前）。
func addWeeksRaw(date time.Time, n int) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if err := bigGuard(guardWeeks, dates.CodeDateOutOfRange, n); err != nil {
		return time.Time{}, err
	}
	return dateRes(o + 7*n)
}

// AddMonths は n か月後。endMode は EndClamp・EndOverflow・EndKeep。
func AddMonths(date time.Time, n, endMode int) (time.Time, error) {
	r0, err := addMonthsRaw(date, n, endMode)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddMonths, date, n, endMode)
	}
	return r0, err
}

// addMonthsRaw は AddMonths の本体（エラーの文に「見る引数」を付ける前）。
func addMonthsRaw(date time.Time, n, endMode int) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	r, err := AddMonthsOrd(o, n, endMode)
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(r)
}

// AddYears は n 年後。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う。
func AddYears(date time.Time, n, leapMode int) (time.Time, error) {
	r0, err := addYearsRaw(date, n, leapMode)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddYears, date, n, leapMode)
	}
	return r0, err
}

// addYearsRaw は AddYears の本体（エラーの文に「見る引数」を付ける前）。
func addYearsRaw(date time.Time, n, leapMode int) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if leapMode != 0 && leapMode != 1 {
		return time.Time{}, InvalidErr("leap_mode は 0 か 1 です", comcodes.CodeBadEnum)
	}
	if err := bigGuard(guardMonths, dates.CodeYearOutOfRange, n); err != nil {
		return time.Time{}, err
	}
	y, m, d := FromOrd(o)
	y2 := y + n
	if err := NeedYear(y2); err != nil {
		return time.Time{}, err
	}
	if m == 2 && d == 29 && !IsLeap(y2) {
		if leapMode == 0 {
			return dateRes(ToOrd(y2, 2, 28))
		}
		return dateRes(ToOrd(y2, 3, 1))
	}
	return dateRes(ToOrd(y2, m, d))
}

// AddYMD は年・月・日をまとめて足す（年月を先に足し、あとで日を足す）。
func AddYMD(date time.Time, years, months, days, endMode int) (time.Time, error) {
	r0, err := addYMDRaw(date, years, months, days, endMode)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddYmd, date, years, months, days, endMode)
	}
	return r0, err
}

// addYMDRaw は AddYMD の本体（エラーの文に「見る引数」を付ける前）。
func addYMDRaw(date time.Time, years, months, days, endMode int) (time.Time, error) {
	if endMode < 0 || endMode > 2 { // 列挙の番号の検査が先（範囲の検査より。docs/boundary-rules.md の 4）
		return time.Time{}, InvalidErr("月末の扱いは 0・1・2 です", comcodes.CodeBadEnum)
	}
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if err := bigGuard(guardMonths, dates.CodeDateOutOfRange, years, months); err != nil {
		return time.Time{}, err
	}
	if err := bigGuard(guardDays, dates.CodeDateOutOfRange, days); err != nil {
		return time.Time{}, err
	}
	r, err := AddMonthsOrd(o, years*12+months, endMode)
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(r + days)
}

// DiffDays は日数の差（to - from）。
func DiffDays(from, to time.Time) (int, error) {
	r0, err := diffDaysRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffDays, from, to)
	}
	return r0, err
}

// diffDaysRaw は DiffDays の本体（エラーの文に「見る引数」を付ける前）。
func diffDaysRaw(from, to time.Time) (int, error) {
	a, b, err := ord2(from, to)
	if err != nil {
		return 0, err
	}
	return b - a, nil
}

// DiffWeeks は週数の差（0 の方へ切り捨て）。
func DiffWeeks(from, to time.Time) (int, error) {
	r0, err := diffWeeksRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffWeeks, from, to)
	}
	return r0, err
}

// diffWeeksRaw は DiffWeeks の本体（エラーの文に「見る引数」を付ける前）。
func diffWeeksRaw(from, to time.Time) (int, error) {
	a, b, err := ord2(from, to)
	if err != nil {
		return 0, err
	}
	return truncDiv(b-a, 7), nil
}

// DiffMonths は満の月数（AddMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）。
func DiffMonths(from, to time.Time) (int, error) {
	r0, err := diffMonthsRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffMonths, from, to)
	}
	return r0, err
}

// diffMonthsRaw は DiffMonths の本体（エラーの文に「見る引数」を付ける前）。
func diffMonthsRaw(from, to time.Time) (int, error) {
	a, b, err := ord2(from, to)
	if err != nil {
		return 0, err
	}
	return diffMonths(a, b), nil
}

// DiffYears は満の年数（0 の方へ切り捨て）。
func DiffYears(from, to time.Time) (int, error) {
	r0, err := diffYearsRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffYears, from, to)
	}
	return r0, err
}

// diffYearsRaw は DiffYears の本体（エラーの文に「見る引数」を付ける前）。
func diffYearsRaw(from, to time.Time) (int, error) {
	a, b, err := ord2(from, to)
	if err != nil {
		return 0, err
	}
	return truncDiv(diffMonths(a, b), 12), nil
}

// DiffYMD は []int{年, 月, 日}。to が from より前なら INVALID。
func DiffYMD(from, to time.Time) ([]int, error) {
	r0, err := diffYMDRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffYmd, from, to)
	}
	return r0, err
}

// diffYMDRaw は DiffYMD の本体（エラーの文に「見る引数」を付ける前）。
func diffYMDRaw(from, to time.Time) ([]int, error) {
	a, b, err := ord2(from, to)
	if err != nil {
		return nil, err
	}
	if b < a {
		return nil, InvalidErr("終了日が開始日より前です", CodeEndBeforeStart)
	}
	m := diffMonths(a, b)
	// a から m か月後は b を超えない日付（同じ年月以前）なので、誤りは起こらない。
	base, _ := AddMonthsOrd(a, m, 0)
	return []int{m / 12, m % 12, b - base}, nil
}

// FirstOfMonth は月初め。
func FirstOfMonth(date time.Time) (time.Time, error) {
	r0, err := firstOfMonthRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcFirstOfMonth, date)
	}
	return r0, err
}

// firstOfMonthRaw は FirstOfMonth の本体（エラーの文に「見る引数」を付ける前）。
func firstOfMonthRaw(date time.Time) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	y, m, _ := FromOrd(o)
	return dateRes(ToOrd(y, m, 1))
}

// EndOfMonth は月末。
func EndOfMonth(date time.Time) (time.Time, error) {
	r0, err := endOfMonthRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcEndOfMonth, date)
	}
	return r0, err
}

// endOfMonthRaw は EndOfMonth の本体（エラーの文に「見る引数」を付ける前）。
func endOfMonthRaw(date time.Time) (time.Time, error) {
	o, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	y, m, _ := FromOrd(o)
	return dateRes(ToOrd(y, m, Dim(y, m)))
}

// DaysInMonth はその月の日数。
func DaysInMonth(year, month int) (int, error) {
	r0, err := daysInMonthRaw(year, month)
	if err != nil {
		err = comcodes.Look(err, lookCalcDaysInMonth, year, month)
	}
	return r0, err
}

// daysInMonthRaw は DaysInMonth の本体（エラーの文に「見る引数」を付ける前）。
func daysInMonthRaw(year, month int) (int, error) {
	if err := NeedMonth(month); err != nil {
		return 0, err
	}
	if err := NeedYear(year); err != nil {
		return 0, err
	}
	return Dim(year, month), nil
}

// IsLeapYear はうるう年か。
func IsLeapYear(year int) (bool, error) {
	r0, err := isLeapYearRaw(year)
	if err != nil {
		err = comcodes.Look(err, lookCalcIsLeapYear, year)
	}
	return r0, err
}

// isLeapYearRaw は IsLeapYear の本体（エラーの文に「見る引数」を付ける前）。
func isLeapYearRaw(year int) (bool, error) {
	if err := NeedYear(year); err != nil {
		return false, err
	}
	return IsLeap(year), nil
}

// DayOfYear は年の通し日（1 月 1 日が 1）。
func DayOfYear(date time.Time) (int, error) {
	r0, err := dayOfYearRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcDayOfYear, date)
	}
	return r0, err
}

// dayOfYearRaw は DayOfYear の本体（エラーの文に「見る引数」を付ける前）。
func dayOfYearRaw(date time.Time) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	y, _, _ := FromOrd(n)
	return n - ToOrd(y, 1, 1) + 1, nil
}

// AddYearMonth は年月（YYYY-MM）に n か月を足す。
func AddYearMonth(ym string, n int) (string, error) {
	r0, err := addYearMonthRaw(ym, n)
	if err != nil {
		err = comcodes.Look(err, lookCalcAddYearMonth, ym, n)
	}
	return r0, err
}

// addYearMonthRaw は AddYearMonth の本体（エラーの文に「見る引数」を付ける前）。
func addYearMonthRaw(ym string, n int) (string, error) {
	y, m, err := ParseYM(ym)
	if err != nil {
		return "", err
	}
	if err := bigGuard(guardMonths, dates.CodeDateOutOfRange, n); err != nil {
		return "", err
	}
	y2, m2, err := YmAdd(y, m, n)
	if err != nil {
		return "", err
	}
	return FmtYM(y2, m2), nil
}

// DiffYearMonth は年月の差（か月）。
func DiffYearMonth(fromYM, toYM string) (int, error) {
	r0, err := diffYearMonthRaw(fromYM, toYM)
	if err != nil {
		err = comcodes.Look(err, lookCalcDiffYearMonth, fromYM, toYM)
	}
	return r0, err
}

// diffYearMonthRaw は DiffYearMonth の本体（エラーの文に「見る引数」を付ける前）。
func diffYearMonthRaw(fromYM, toYM string) (int, error) {
	fy, fm, err := ParseYM(fromYM)
	if err != nil {
		return 0, err
	}
	ty, tm, err := ParseYM(toYM)
	if err != nil {
		return 0, err
	}
	return (ty*12 + tm) - (fy*12 + fm), nil
}

// ListYearMonths は両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると RANGE。
func ListYearMonths(fromYM, toYM string) ([]string, error) {
	r0, err := listYearMonthsRaw(fromYM, toYM)
	if err != nil {
		err = comcodes.Look(err, lookCalcListYearMonths, fromYM, toYM)
	}
	return r0, err
}

// listYearMonthsRaw は ListYearMonths の本体（エラーの文に「見る引数」を付ける前）。
func listYearMonthsRaw(fromYM, toYM string) ([]string, error) {
	fy, fm, err := ParseYM(fromYM)
	if err != nil {
		return nil, err
	}
	ty, tm, err := ParseYM(toYM)
	if err != nil {
		return nil, err
	}
	cnt := (ty*12 + tm) - (fy*12 + fm) + 1
	if cnt <= 0 {
		return []string{}, nil
	}
	if cnt > ListLimit {
		return nil, RangeErr("一覧が 3,700 個を超えます", CodeListTooLong)
	}
	out := make([]string, 0, cnt)
	for i := 0; i < cnt; i++ {
		y, m, _ := YmAdd(fy, fm, i) // fy-fm から i か月後は to の年月以前なので範囲内
		out = append(out, FmtYM(y, m))
	}
	return out, nil
}

// WeekStart は週の始まりの日（start 0=月曜始まり、1=日曜始まり）。
func WeekStart(date time.Time, start int) (time.Time, error) {
	r0, err := weekStartRaw(date, start)
	if err != nil {
		err = comcodes.Look(err, lookCalcWeekStart, date, start)
	}
	return r0, err
}

// weekStartRaw は WeekStart の本体（エラーの文に「見る引数」を付ける前）。
func weekStartRaw(date time.Time, start int) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	off, err := weekOffset(n, start)
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(n - off)
}

// WeekEnd は週の終わりの日。
func WeekEnd(date time.Time, start int) (time.Time, error) {
	r0, err := weekEndRaw(date, start)
	if err != nil {
		err = comcodes.Look(err, lookCalcWeekEnd, date, start)
	}
	return r0, err
}

// weekEndRaw は WeekEnd の本体（エラーの文に「見る引数」を付ける前）。
func weekEndRaw(date time.Time, start int) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	off, err := weekOffset(n, start)
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(n - off + 6)
}

// ISOWeek は ISO 週番号。
func ISOWeek(date time.Time) (int, error) {
	r0, err := iSOWeekRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcIsoWeek, date)
	}
	return r0, err
}

// iSOWeekRaw は ISOWeek の本体（エラーの文に「見る引数」を付ける前）。
func iSOWeekRaw(date time.Time) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	th := n - IsoWd(n) + 4
	y, _, _ := FromOrd(th)
	return FloorDiv(th-ToOrd(y, 1, 1), 7) + 1, nil
}

// ISOWeekYear は ISO 週の年。
func ISOWeekYear(date time.Time) (int, error) {
	r0, err := iSOWeekYearRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcIsoWeekYear, date)
	}
	return r0, err
}

// iSOWeekYearRaw は ISOWeekYear の本体（エラーの文に「見る引数」を付ける前）。
func iSOWeekYearRaw(date time.Time) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	y, _, _ := FromOrd(n - IsoWd(n) + 4)
	return y, nil
}

// WeekOfMonth は 1 日を含む週を第 1 週として、何週目か。
func WeekOfMonth(date time.Time, start int) (int, error) {
	r0, err := weekOfMonthRaw(date, start)
	if err != nil {
		err = comcodes.Look(err, lookCalcWeekOfMonth, date, start)
	}
	return r0, err
}

// weekOfMonthRaw は WeekOfMonth の本体（エラーの文に「見る引数」を付ける前）。
func weekOfMonthRaw(date time.Time, start int) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	y, m, d := FromOrd(n)
	off, err := weekOffset(ToOrd(y, m, 1), start)
	if err != nil {
		return 0, err
	}
	return (off+d-1)/7 + 1, nil
}

// FiscalYear は年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）。
func FiscalYear(date time.Time, startMonth int) (int, error) {
	r0, err := fiscalYearRaw(date, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcFiscalYear, date, startMonth)
	}
	return r0, err
}

// fiscalYearRaw は FiscalYear の本体（エラーの文に「見る引数」を付ける前）。
func fiscalYearRaw(date time.Time, startMonth int) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	if err := needStart(startMonth); err != nil {
		return 0, err
	}
	y, m, _ := FromOrd(n)
	if m >= startMonth {
		return y, nil
	}
	return y - 1, nil
}

// FiscalYearStart は年度の初日。
func FiscalYearStart(fiscalYear, startMonth int) (time.Time, error) {
	r0, err := fiscalYearStartRaw(fiscalYear, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcFiscalYearStart, fiscalYear, startMonth)
	}
	return r0, err
}

// fiscalYearStartRaw は FiscalYearStart の本体（エラーの文に「見る引数」を付ける前）。
func fiscalYearStartRaw(fiscalYear, startMonth int) (time.Time, error) {
	if err := needStart(startMonth); err != nil {
		return time.Time{}, err
	}
	if err := NeedYear(fiscalYear); err != nil {
		return time.Time{}, err
	}
	return dateRes(ToOrd(fiscalYear, startMonth, 1))
}

// FiscalYearEnd は年度の末日。
func FiscalYearEnd(fiscalYear, startMonth int) (time.Time, error) {
	r0, err := fiscalYearEndRaw(fiscalYear, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcFiscalYearEnd, fiscalYear, startMonth)
	}
	return r0, err
}

// fiscalYearEndRaw は FiscalYearEnd の本体（エラーの文に「見る引数」を付ける前）。
func fiscalYearEndRaw(fiscalYear, startMonth int) (time.Time, error) {
	if err := needStart(startMonth); err != nil {
		return time.Time{}, err
	}
	if err := NeedYear(fiscalYear); err != nil {
		return time.Time{}, err
	}
	if startMonth == 1 {
		return dateRes(ToOrd(fiscalYear, 12, 31))
	}
	if err := NeedYear(fiscalYear + 1); err != nil {
		return time.Time{}, err
	}
	return dateRes(ToOrd(fiscalYear+1, startMonth, 1) - 1)
}

// FiscalQuarter は四半期（1〜4）。
func FiscalQuarter(date time.Time, startMonth int) (int, error) {
	r0, err := fiscalQuarterRaw(date, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcFiscalQuarter, date, startMonth)
	}
	return r0, err
}

// fiscalQuarterRaw は FiscalQuarter の本体（エラーの文に「見る引数」を付ける前）。
func fiscalQuarterRaw(date time.Time, startMonth int) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	if err := needStart(startMonth); err != nil {
		return 0, err
	}
	_, _, k := fiscalK(n, startMonth)
	return k/3 + 1, nil
}

// QuarterStart は四半期の初日。
func QuarterStart(date time.Time, startMonth int) (time.Time, error) {
	r0, err := quarterStartRaw(date, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcQuarterStart, date, startMonth)
	}
	return r0, err
}

// quarterStartRaw は QuarterStart の本体（エラーの文に「見る引数」を付ける前）。
func quarterStartRaw(date time.Time, startMonth int) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if err := needStart(startMonth); err != nil {
		return time.Time{}, err
	}
	y, m, k := fiscalK(n, startMonth)
	y2, m2, err := YmAdd(y, m, -(k % 3))
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(ToOrd(y2, m2, 1))
}

// QuarterEnd は四半期の末日。
func QuarterEnd(date time.Time, startMonth int) (time.Time, error) {
	r0, err := quarterEndRaw(date, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcQuarterEnd, date, startMonth)
	}
	return r0, err
}

// quarterEndRaw は QuarterEnd の本体（エラーの文に「見る引数」を付ける前）。
func quarterEndRaw(date time.Time, startMonth int) (time.Time, error) {
	n, err := ord(date)
	if err != nil {
		return time.Time{}, err
	}
	if err := needStart(startMonth); err != nil {
		return time.Time{}, err
	}
	y, m, k := fiscalK(n, startMonth)
	y2, m2, err := YmAdd(y, m, 3-(k%3))
	if err != nil {
		return time.Time{}, err
	}
	return dateRes(ToOrd(y2, m2, 1) - 1)
}

// FiscalHalf は 1 上期・2 下期。
func FiscalHalf(date time.Time, startMonth int) (int, error) {
	r0, err := fiscalHalfRaw(date, startMonth)
	if err != nil {
		err = comcodes.Look(err, lookCalcFiscalHalf, date, startMonth)
	}
	return r0, err
}

// fiscalHalfRaw は FiscalHalf の本体（エラーの文に「見る引数」を付ける前）。
func fiscalHalfRaw(date time.Time, startMonth int) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	if err := needStart(startMonth); err != nil {
		return 0, err
	}
	_, _, k := fiscalK(n, startMonth)
	if k < 6 {
		return 1, nil
	}
	return 2, nil
}

func four(a, b, c, d time.Time) ([4]int, error) {
	var r [4]int
	for i, t := range [4]time.Time{a, b, c, d} {
		n, err := ord(t)
		if err != nil {
			return r, err
		}
		r[i] = n
	}
	if r[0] > r[1] || r[2] > r[3] {
		return r, InvalidErr("期間の始めが終わりより後です", CodePeriodReversed)
	}
	return r, nil
}

// Overlaps は 2 つの期間（両端を含む）が重なるか。
func Overlaps(aFrom, aTo, bFrom, bTo time.Time) (bool, error) {
	r0, err := overlapsRaw(aFrom, aTo, bFrom, bTo)
	if err != nil {
		err = comcodes.Look(err, lookCalcOverlaps, aFrom, aTo, bFrom, bTo)
	}
	return r0, err
}

// overlapsRaw は Overlaps の本体（エラーの文に「見る引数」を付ける前）。
func overlapsRaw(aFrom, aTo, bFrom, bTo time.Time) (bool, error) {
	r, err := four(aFrom, aTo, bFrom, bTo)
	if err != nil {
		return false, err
	}
	return maxInt(r[0], r[2]) <= minInt(r[1], r[3]), nil
}

// OverlapDays は 2 つの期間が重なる日数。
func OverlapDays(aFrom, aTo, bFrom, bTo time.Time) (int, error) {
	r0, err := overlapDaysRaw(aFrom, aTo, bFrom, bTo)
	if err != nil {
		err = comcodes.Look(err, lookCalcOverlapDays, aFrom, aTo, bFrom, bTo)
	}
	return r0, err
}

// overlapDaysRaw は OverlapDays の本体（エラーの文に「見る引数」を付ける前）。
func overlapDaysRaw(aFrom, aTo, bFrom, bTo time.Time) (int, error) {
	r, err := four(aFrom, aTo, bFrom, bTo)
	if err != nil {
		return 0, err
	}
	d := minInt(r[1], r[3]) - maxInt(r[0], r[2]) + 1
	if d < 0 {
		d = 0
	}
	return d, nil
}

func maxInt(a, b int) int {
	if a > b {
		return a
	}
	return b
}

func minInt(a, b int) int {
	if a < b {
		return a
	}
	return b
}

// ListDays は期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。
// 3,700 個を超えると RANGE。
func ListDays(from, to time.Time, weekdays int) ([]time.Time, error) {
	r0, err := listDaysRaw(from, to, weekdays)
	if err != nil {
		err = comcodes.Look(err, lookCalcListDays, from, to, weekdays)
	}
	return r0, err
}

// listDaysRaw は ListDays の本体（エラーの文に「見る引数」を付ける前）。
func listDaysRaw(from, to time.Time, weekdays int) ([]time.Time, error) {
	f, t, err := ord2(from, to)
	if err != nil {
		return nil, err
	}
	if weekdays < 1 || weekdays > 127 {
		return nil, InvalidErr("weekdays は 1〜127 です", CodeBadWeekdayMask)
	}
	out := []time.Time{}
	for n := f; n <= t; n++ {
		if weekdays&(1<<uint(IsoWd(n)-1)) != 0 {
			d, _ := DateOf(n) // n は ord2 が確かめた範囲の中
			out = append(out, d)
			if len(out) > ListLimit {
				return nil, RangeErr("一覧が 3,700 個を超えます", CodeListTooLong)
			}
		}
	}
	return out, nil
}

// IsValidDate は YYYY-MM-DD（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true。
func IsValidDate(text string) bool {
	_, err := ParseISO(text)
	return err == nil
}

// EraOf は元号（令和 など）。1873-01-01〜2099-12-31 の外は RANGE。
func EraOf(date time.Time) (string, error) {
	r0, err := eraOfRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookWarekiEraOf, date)
	}
	return r0, err
}

// eraOfRaw は EraOf の本体（エラーの文に「見る引数」を付ける前）。
func eraOfRaw(date time.Time) (string, error) {
	n, err := ord(date)
	if err != nil {
		return "", err
	}
	i, err := EraOfOrd(n)
	if err != nil {
		return "", err
	}
	return Eras[i].Name, nil
}

// EraYear は元号の年（元年は 1）。
func EraYear(date time.Time) (int, error) {
	r0, err := eraYearRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookWarekiEraYear, date)
	}
	return r0, err
}

// eraYearRaw は EraYear の本体（エラーの文に「見る引数」を付ける前）。
func eraYearRaw(date time.Time) (int, error) {
	n, err := ord(date)
	if err != nil {
		return 0, err
	}
	_, y, err := EraParts(n)
	return y, err
}

// EraRows は元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字）。
func EraRows() [][]string {
	out := make([][]string, len(Eras))
	for i, e := range Eras {
		end := ""
		if e.HasEnd {
			end = FmtDate(e.End)
		}
		out[i] = []string{e.Name, e.Abbr, FmtDate(e.Start), end}
	}
	return out
}

// ToSeireki は元号（令和・R・令）と年から西暦の年。元号の期間に無い年は INVALID、1873〜2099 年の外は RANGE。
func ToSeireki(era string, year int) (int, error) {
	r0, err := toSeirekiRaw(era, year)
	if err != nil {
		err = comcodes.Look(err, lookWarekiToSeireki, era, year)
	}
	return r0, err
}

// toSeirekiRaw は ToSeireki の本体（エラーの文に「見る引数」を付ける前）。
func toSeirekiRaw(era string, year int) (int, error) {
	i, ok := eraByName(era)
	if !ok || year < 1 {
		return 0, InvalidErr("元号か年が不正です", CodeBadEraNameOrYear)
	}
	e := Eras[i]
	sy, _, _ := FromOrd(e.Start)
	// year は int 全体を受ける（手本の Python と同じ答え）。足し算であふれないよう、先に引き算の形で比べる
	if e.HasEnd {
		ey, _, _ := FromOrd(e.End)
		if year > ey-sy+1 {
			return 0, InvalidErr("その元号にない年です", CodeNoSuchEraYear)
		}
	}
	if year > WarekiMaxYear-sy+1 {
		return 0, RangeErr("和暦は 1873〜2099 年だけです", dates.CodeWarekiOutOfRange)
	}
	gy := sy + year - 1
	if gy < WarekiMinYear {
		return 0, RangeErr("和暦は 1873〜2099 年だけです", dates.CodeWarekiOutOfRange)
	}
	return gy, nil
}

// 元号の番号（1 明治〜5 令和）は Eras の並び順 + 1。

// splitCode は半角数字 width けたを確かめ、(元号の番号, 年) を返す。
func splitCode(text string, width int) (int, int, error) {
	if len(text) != width || !IsDig(text) {
		return 0, 0, ParseErr(fmt.Sprintf("半角数字 %d けたで書いてください", width), CodeCodeDigits)
	}
	g, yy := atoi(text[:1]), atoi(text[1:3])
	if g < 1 || g > 5 || yy < 1 {
		return 0, 0, InvalidErr("元号の番号（1〜5）か年が不正です", CodeBadEraNumberOrYear)
	}
	return g, yy, nil
}

func needRule(rule int) error {
	if rule != 0 && rule != 1 {
		return InvalidErr("rule は 0（法律どおり）か 1（年度で切り替え）です", comcodes.CodeBadEnum)
	}
	return nil
}

// fiscalFirstYear は改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）。
func fiscalFirstYear(start int) int {
	y, m, d := FromOrd(start)
	if m < 4 || (m == 4 && d <= 1) {
		return y
	}
	return y + 1
}

// eraYears は元号 g の、ルールでの (最初の年, 最後の年)。最後の年が無い（令和）なら hasLast は false。
func eraYears(g, rule int) (first, last int, hasLast bool) {
	e := Eras[g-1]
	if rule == 0 {
		first, _, _ = FromOrd(e.Start)
		if e.HasEnd {
			last, _, _ = FromOrd(e.End)
		}
		return first, last, e.HasEnd
	}
	first = fiscalFirstYear(e.Start)
	if g == len(Eras) {
		return first, 0, false
	}
	return first, fiscalFirstYear(Eras[g].Start), true
}

func codeYear(g, yy, rule int) (int, error) {
	first, last, hasLast := eraYears(g, rule)
	sy, _, _ := FromOrd(Eras[g-1].Start)
	gy := sy + yy - 1
	if gy < first || (hasLast && gy > last) {
		return 0, InvalidErr("その元号にない年です", CodeNoSuchEraYear)
	}
	if gy < WarekiMinYear || gy > WarekiMaxYear {
		return 0, RangeErr("和暦は 1873〜2099 年だけです", dates.CodeWarekiOutOfRange)
	}
	return gy, nil
}

// eraIndex は通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は RANGE。
func eraIndex(n, rule int) (int, error) {
	if _, err := EraOfOrd(n); err != nil { // 範囲の確かめ
		return 0, err
	}
	if rule == 1 {
		y, m, _ := FromOrd(n)
		if m < 4 {
			y--
		}
		n = ToOrd(y, 4, 1) // 年度の初日
	}
	g := 1
	for k, e := range Eras {
		if n >= e.Start {
			g = k + 1
		}
	}
	return g, nil
}

func eraIndexYear(n, rule int) (int, int, error) {
	g, err := eraIndex(n, rule)
	if err != nil {
		return 0, 0, err
	}
	y, _, _ := FromOrd(n)
	sy, _, _ := FromOrd(Eras[g-1].Start)
	return g, y - sy + 1, nil
}

// YearFromCode は元号の番号つきの年 GYY（例 "504" = 令和 4 年）から西暦の年。
//
// 元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。rule は 0 法律どおり・1 年度で切り替え
// （1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は PARSE、番号が 1〜5 の外・
// 年が 00・その元号に無い年・rule が 0/1 以外は INVALID、1873〜2099 年の外は RANGE。
func YearFromCode(text string, rule int) (int, error) {
	r0, err := yearFromCodeRaw(text, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiYearFromCode, text, rule)
	}
	return r0, err
}

// yearFromCodeRaw は YearFromCode の本体（エラーの文に「見る引数」を付ける前）。
func yearFromCodeRaw(text string, rule int) (int, error) {
	g, yy, err := splitCode(text, 3)
	if err != nil {
		return 0, err
	}
	if err := needRule(rule); err != nil {
		return 0, err
	}
	return codeYear(g, yy, rule)
}

// FromCode は元号の番号つきの日付 GYYMMDD（例 "5040401" = 令和 4 年 4 月 1 日）を日付にする。
//
// 年までは YearFromCode と同じ決まり。存在しない日や、そのルールでその元号にならない日
// （rule 0 の "4310501" = 平成 31 年 5 月 1 日 など）は INVALID。
func FromCode(text string, rule int) (time.Time, error) {
	r0, err := fromCodeRaw(text, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiFromCode, text, rule)
	}
	return r0, err
}

// fromCodeRaw は FromCode の本体（エラーの文に「見る引数」を付ける前）。
func fromCodeRaw(text string, rule int) (time.Time, error) {
	g, yy, err := splitCode(text, 7)
	if err != nil {
		return time.Time{}, err
	}
	if err := needRule(rule); err != nil {
		return time.Time{}, err
	}
	gy, err := codeYear(g, yy, rule)
	if err != nil {
		return time.Time{}, err
	}
	m, d := atoi(text[3:5]), atoi(text[5:7])
	if m < 1 || m > 12 || d < 1 || d > Dim(gy, m) {
		return time.Time{}, InvalidErr("存在しない日です", comcodes.CodeNoSuchDate)
	}
	n := ToOrd(gy, m, d)
	got, err := eraIndex(n, rule)
	if err != nil {
		return time.Time{}, err
	}
	if got != g {
		return time.Time{}, InvalidErr("その元号の期間にない日です", dates.CodeOutsideEra)
	}
	return dateRes(n)
}

// ToCode は日付を元号の番号つきの 7 けた GYYMMDD にする（例 2022-04-01 → "5040401"）。
// 1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
func ToCode(date time.Time, rule int) (string, error) {
	r0, err := toCodeRaw(date, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiToCode, date, rule)
	}
	return r0, err
}

// toCodeRaw は ToCode の本体（エラーの文に「見る引数」を付ける前）。
func toCodeRaw(date time.Time, rule int) (string, error) {
	n, err := ord(date)
	if err != nil {
		return "", err
	}
	if _, err := EraOfOrd(n); err != nil {
		return "", err
	}
	if err := needRule(rule); err != nil {
		return "", err
	}
	g, yy, err := eraIndexYear(n, rule)
	if err != nil {
		return "", err
	}
	_, m, d := FromOrd(n)
	return fmt.Sprintf("%d%02d%02d%02d", g, yy, m, d), nil
}

// CodeToYmd は元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。
// 決まりは FromCode と同じ。
func CodeToYmd(text string, rule int) (string, error) {
	r0, err := codeToYmdRaw(text, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiCodeToYmd, text, rule)
	}
	return r0, err
}

// codeToYmdRaw は CodeToYmd の本体（エラーの文に「見る引数」を付ける前）。
func codeToYmdRaw(text string, rule int) (string, error) {
	t, err := FromCode(text, rule)
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%04d%02d%02d", t.Year(), int(t.Month()), t.Day()), nil
}

// YmdToCode は西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
// 半角数字 8 けた以外は PARSE、存在しない日は INVALID、1873-01-01〜2099-12-31 の外は RANGE（rule より先）。
func YmdToCode(text string, rule int) (string, error) {
	r0, err := ymdToCodeRaw(text, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiYmdToCode, text, rule)
	}
	return r0, err
}

// ymdToCodeRaw は YmdToCode の本体（エラーの文に「見る引数」を付ける前）。
func ymdToCodeRaw(text string, rule int) (string, error) {
	if len(text) != 8 || !IsDig(text) {
		return "", ParseErr("半角数字 8 けたで書いてください", CodeCodeDigits)
	}
	y, m, d := atoi(text[:4]), atoi(text[4:6]), atoi(text[6:])
	if y < 1 || m < 1 || m > 12 || d < 1 || d > Dim(y, m) {
		return "", InvalidErr("存在しない日です", comcodes.CodeNoSuchDate)
	}
	t, err := dateRes(ToOrd(y, m, d))
	if err != nil {
		return "", err
	}
	return ToCode(t, rule)
}

// FormatWithRule は元号の切り替わりのルールを選んで和暦の文字列にする。style は dates.wareki.format と同じ
// （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は dates.wareki.format と同じ答え。
// 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。
// 1873-01-01〜2099-12-31 の外は RANGE（style・rule より先）。style・rule の範囲外は INVALID。
func FormatWithRule(date time.Time, style, rule int) (string, error) {
	r0, err := formatWithRuleRaw(date, style, rule)
	if err != nil {
		err = comcodes.Look(err, lookWarekiFormatWithRule, date, style, rule)
	}
	return r0, err
}

// formatWithRuleRaw は FormatWithRule の本体（エラーの文に「見る引数」を付ける前）。
func formatWithRuleRaw(date time.Time, style, rule int) (string, error) {
	n, err := ord(date)
	if err != nil {
		return "", err
	}
	if _, err := EraOfOrd(n); err != nil {
		return "", err
	}
	if style < 0 || style > 3 {
		return "", InvalidErr("style は 0〜3 です", comcodes.CodeBadEnum)
	}
	if err := needRule(rule); err != nil {
		return "", err
	}
	g, ey, err := eraIndexYear(n, rule)
	if err != nil {
		return "", err
	}
	_, m, d := FromOrd(n)
	kanji, letter := Eras[g-1].Name, Eras[g-1].Abbr
	switch style {
	case 0:
		ys := strconv.Itoa(ey)
		if ey == 1 {
			ys = "元"
		}
		return fmt.Sprintf("%s%s年%d月%d日", kanji, ys, m, d), nil
	case 1:
		return fmt.Sprintf("%s%d年%d月%d日", kanji, ey, m, d), nil
	case 2:
		return fmt.Sprintf("%s%d.%d.%d", letter, ey, m, d), nil
	}
	return fmt.Sprintf("%s%02d.%02d.%02d", letter, ey, m, d), nil
}

func eto(i int) string {
	s := []rune(stems)
	b := []rune(branches)
	return string(s[i%10]) + string(b[i%12])
}

// EtoOfYear は年の干支（年の切り替わりは 1 月 1 日で、立春ではない）。
func EtoOfYear(year int) (string, error) {
	r0, err := etoOfYearRaw(year)
	if err != nil {
		err = comcodes.Look(err, lookCalcEtoOfYear, year)
	}
	return r0, err
}

// etoOfYearRaw は EtoOfYear の本体（エラーの文に「見る引数」を付ける前）。
func etoOfYearRaw(year int) (string, error) {
	if err := NeedYear(year); err != nil {
		return "", err
	}
	return eto(FloorMod(year-4, 60)), nil
}

// EtoOfDay は日の干支（60 日の周期。2000-01-01 は戊午）。
func EtoOfDay(date time.Time) (string, error) {
	r0, err := etoOfDayRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookCalcEtoOfDay, date)
	}
	return r0, err
}

// etoOfDayRaw は EtoOfDay の本体（エラーの文に「見る引数」を付ける前）。
func etoOfDayRaw(date time.Time) (string, error) {
	n, err := ord(date)
	if err != nil {
		return "", err
	}
	return eto(FloorMod(n+1721425+49, 60)), nil
}

// SchoolGrade は基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）。
func SchoolGrade(birth, on time.Time) (int, error) {
	r0, err := schoolGradeRaw(birth, on)
	if err != nil {
		err = comcodes.Look(err, lookAgesSchoolGrade, birth, on)
	}
	return r0, err
}

// schoolGradeRaw は SchoolGrade の本体（エラーの文に「見る引数」を付ける前）。
func schoolGradeRaw(birth, on time.Time) (int, error) {
	b, o, err := ord2(birth, on)
	if err != nil {
		return 0, err
	}
	if o < b {
		return 0, InvalidErr("基準日が生年月日より前です", dates.CodeBaseBeforeBirth)
	}
	by, bm, bd := FromOrd(b)
	oy, om, _ := FromOrd(o)
	schoolYear := oy
	if om < 4 {
		schoolYear = oy - 1
	}
	entry := by + 7
	if bm*100+bd <= 401 {
		entry = by + 6
	}
	g := schoolYear - entry + 1
	if g < 1 {
		return 0, nil
	}
	if g > 12 {
		return 13, nil
	}
	return g, nil
}
