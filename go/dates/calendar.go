package dates

import (
	"fmt"
	"time"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// 休みの種類（BusinessCalendar のフラグ）。
const (
	// OffSat は土曜。
	OffSat = 0x01
	// OffSun は日曜。
	OffSun = 0x02
	// OffHoliday は祝日・休日。
	OffHoliday = 0x04
	// OffYearEnd は 12/29〜1/3（官公庁・多くの会社）。
	OffYearEnd = 0x08
	// OffBank は 12/31〜1/3（銀行）。
	OffBank = 0x10
)

// maxConsecutiveOff は、休みが続きすぎる設定で止まらないための上限。
const maxConsecutiveOff = 366

// BusinessCalendar は営業日のカレンダー。作ったあとは変更できない（複数の goroutine から使える）。
//
//	cal := dates.Standard                      // 土日祝休み
//	company := dates.Government.WithClosedDays( // ＋年末年始 ＋会社の休み
//		[]time.Time{time.Date(2026, 8, 13, 0, 0, 0, 0, time.UTC)})
//	d, err := cal.AddBusinessDays(time.Date(2026, 12, 25, 0, 0, 0, 0, time.UTC), 3)
type BusinessCalendar struct {
	flags  int
	closed map[time.Time]bool
}

var (
	// Standard は土日祝休み。
	Standard = NewBusinessCalendar(OffSat | OffSun | OffHoliday)
	// Government は土日祝と 12/29〜1/3 が休み。
	Government = NewBusinessCalendar(OffSat | OffSun | OffHoliday | OffYearEnd)
	// Bank は土日祝と 12/31〜1/3 が休み（銀行）。
	Bank = NewBusinessCalendar(OffSat | OffSun | OffHoliday | OffBank)
)

// NewBusinessCalendar は Off* の組み合わせからカレンダーを作る。
func NewBusinessCalendar(flags int) *BusinessCalendar {
	return &BusinessCalendar{flags: flags}
}

// WithClosedDays は会社独自の休み（創立記念日・夏季休業など）を足した新しいカレンダーを返す。
func (c *BusinessCalendar) WithClosedDays(days []time.Time) *BusinessCalendar {
	m := make(map[time.Time]bool, len(c.closed)+len(days))
	for k := range c.closed {
		m[k] = true
	}
	for _, d := range days {
		m[day(d)] = true
	}
	return &BusinessCalendar{flags: c.flags, closed: m}
}

// Flags は休みの種類（Off* の組み合わせ）。
func (c *BusinessCalendar) Flags() int { return c.flags }

// IsBusinessDay は営業日なら true。祝日を見る設定で範囲外の年は RANGE。
func (c *BusinessCalendar) IsBusinessDay(date time.Time) (bool, error) {
	r0, err := c.isBusinessDayRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarIsBusinessDay, date)
	}
	return r0, err
}

// isBusinessDayRaw は IsBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) isBusinessDayRaw(date time.Time) (bool, error) {
	date = day(date)
	w := date.Weekday()
	m, d := int(date.Month()), date.Day()
	if c.flags&OffSat != 0 && w == time.Saturday {
		return false, nil
	}
	if c.flags&OffSun != 0 && w == time.Sunday {
		return false, nil
	}
	if c.flags&OffYearEnd != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) {
		return false, nil
	}
	if c.flags&OffBank != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3)) {
		return false, nil
	}
	if c.flags&OffHoliday != 0 {
		h, err := IsHoliday(date)
		if err != nil {
			return false, err
		}
		if h {
			return false, nil
		}
	}
	return !c.closed[date], nil
}

func (c *BusinessCalendar) step(d time.Time, step int) (time.Time, error) {
	for i := 0; i < maxConsecutiveOff; i++ {
		d = plusDays(d, step)
		if d.Year() < 1 || d.Year() > 9999 {
			return time.Time{}, newErr(KindRange, "日付が範囲外になりました", CodeDateOutOfRange)
		}
		ok, err := c.IsBusinessDay(d)
		if err != nil {
			return time.Time{}, err
		}
		if ok {
			return d, nil
		}
	}
	return time.Time{}, newErr(KindInvalid, "営業日が見つかりません（休みが続きすぎます）", CodeNoBusinessDay)
}

// AddBusinessDays は n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）。
func (c *BusinessCalendar) AddBusinessDays(date time.Time, n int) (time.Time, error) {
	r0, err := c.addBusinessDaysRaw(date, n)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarAddBusinessDays, date, n)
	}
	return r0, err
}

// addBusinessDaysRaw は AddBusinessDays の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) addBusinessDaysRaw(date time.Time, n int) (time.Time, error) {
	s, cnt := 1, n
	if n < 0 {
		s, cnt = -1, -n
	}
	d := day(date)
	var err error
	for i := 0; i < cnt; i++ {
		if d, err = c.step(d, s); err != nil {
			return time.Time{}, err
		}
	}
	return d, nil
}

// Adjust は休みの日を営業日に寄せる。営業日ならそのまま。
func (c *BusinessCalendar) Adjust(date time.Time, mode Adjust) (time.Time, error) {
	r0, err := c.adjustRaw(date, mode)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarAdjust, date, mode)
	}
	return r0, err
}

// adjustRaw は Adjust の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) adjustRaw(date time.Time, mode Adjust) (time.Time, error) {
	date = day(date)
	if mode == AdjustNone {
		return date, nil
	}
	ok, err := c.IsBusinessDay(date)
	if err != nil {
		return time.Time{}, err
	}
	if ok {
		return date, nil
	}
	switch mode {
	case AdjustFollowing:
		return c.step(date, 1)
	case AdjustPreceding:
		return c.step(date, -1)
	case AdjustModifiedFollowing:
		f, err := c.step(date, 1)
		if err != nil {
			return time.Time{}, err
		}
		if f.Month() == date.Month() {
			return f, nil
		}
		return c.step(date, -1)
	case AdjustModifiedPreceding:
		p, err := c.step(date, -1)
		if err != nil {
			return time.Time{}, err
		}
		if p.Month() == date.Month() {
			return p, nil
		}
		return c.step(date, 1)
	}
	return time.Time{}, newErr(KindInvalid, "寄せ方が不正です", comcodes.CodeBadEnum)
}

// CountBusinessDays は from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）。
func (c *BusinessCalendar) CountBusinessDays(from, to time.Time) (int, error) {
	r0, err := c.countBusinessDaysRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarCountBusinessDays, from, to)
	}
	return r0, err
}

// countBusinessDaysRaw は CountBusinessDays の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) countBusinessDaysRaw(from, to time.Time) (int, error) {
	from, to = day(from), day(to)
	sign := 1
	if from.After(to) {
		from, to = to, from
		sign = -1
	}
	cnt := 0
	days := int(dayNumber(to) - dayNumber(from))
	d := from
	for i := 0; i <= days; i, d = i+1, plusDays(d, 1) {
		ok, err := c.IsBusinessDay(d)
		if err != nil {
			return 0, err
		}
		if ok {
			cnt++
		}
	}
	return cnt * sign, nil
}

// PaymentDate は締め日・支払日の計算（例: 20日締め翌月10日払い）。
//
//	date        取引日（納品日・請求日など）
//	closingDay  締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
//	monthsAfter 締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）
//	payDay      支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）
//	mode        支払日が休みのときの寄せ方
func (c *BusinessCalendar) PaymentDate(date time.Time, closingDay, monthsAfter, payDay int, mode Adjust) (time.Time, error) {
	r0, err := c.paymentDateRaw(date, closingDay, monthsAfter, payDay, mode)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarPaymentDate, date, closingDay, monthsAfter, payDay, mode)
	}
	return r0, err
}

// paymentDateRaw は PaymentDate の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) paymentDateRaw(date time.Time, closingDay, monthsAfter, payDay int, mode Adjust) (time.Time, error) {
	date = day(date)
	if closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120 {
		return time.Time{}, newErr(KindInvalid, "締め日・支払日の指定が不正です", CodeBadPaymentTerms)
	}
	y, m := date.Year(), int(date.Month())
	closeDay := closingDay
	if closingDay == 0 || closingDay > daysInMonth(y, m) {
		closeDay = daysInMonth(y, m)
	}
	total := y*12 + (m - 1)
	if date.Day() > closeDay {
		total++
	}
	total += monthsAfter
	y, m = total/12, total%12+1
	if y > 9999 {
		return time.Time{}, newErr(KindRange, "日付が範囲外になりました", CodeDateOutOfRange)
	}
	pd := payDay
	if payDay == 0 || payDay > daysInMonth(y, m) {
		pd = daysInMonth(y, m)
	}
	return c.Adjust(ymd(y, m, pd), mode)
}

// NthBusinessDayOfMonth はその月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
// n=0 や、その月の営業日の数を超える n は INVALID。
func (c *BusinessCalendar) NthBusinessDayOfMonth(year, month, n int) (time.Time, error) {
	r0, err := c.nthBusinessDayOfMonthRaw(year, month, n)
	if err != nil {
		err = comcodes.Look(err, lookBusinessCalendarNthBusinessDayOfMonth, year, month, n)
	}
	return r0, err
}

// nthBusinessDayOfMonthRaw は NthBusinessDayOfMonth の本体（エラーの文に「見る引数」を付ける前）。
func (c *BusinessCalendar) nthBusinessDayOfMonthRaw(year, month, n int) (time.Time, error) {
	if n == 0 || month < 1 || month > 12 {
		return time.Time{}, newErr(KindInvalid, "n または月が不正です", CodeBadNthOrMonth)
	}
	if year < 1 || year > 9999 {
		return time.Time{}, newErr(KindRange, "日付が範囲外になりました", CodeYearOutOfRange)
	}
	length := daysInMonth(year, month)
	target := n
	if n < 0 {
		target = -n
	}
	count := 0
	for i := 1; i <= length; i++ {
		dd := i
		if n < 0 {
			dd = length + 1 - i
		}
		d := ymd(year, month, dd)
		ok, err := c.IsBusinessDay(d)
		if err != nil {
			return time.Time{}, err
		}
		if ok {
			count++
			if count == target {
				return d, nil
			}
		}
	}
	return time.Time{}, newErr(KindInvalid, fmt.Sprintf("%d年%d月の営業日は %d 日しかありません", year, month, count), CodeNotEnoughBusinessDays)
}

// FirstBusinessDayOfMonth はその月の最初の営業日。
func (c *BusinessCalendar) FirstBusinessDayOfMonth(year, month int) (time.Time, error) {
	return c.NthBusinessDayOfMonth(year, month, 1)
}

// LastBusinessDayOfMonth はその月の最後の営業日（月末の営業日）。
func (c *BusinessCalendar) LastBusinessDayOfMonth(year, month int) (time.Time, error) {
	return c.NthBusinessDayOfMonth(year, month, -1)
}
