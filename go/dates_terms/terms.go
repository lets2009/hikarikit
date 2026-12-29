package datesterms

import (
	"fmt"
	"strings"
	"time"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/dates"
	dc "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// terms は締めと支払い。close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。days: 締め日から何日後か（どちらか一方。無ければ -1）。
type terms struct {
	close, after, pay, days int
}

func (t *terms) spec() string {
	if t.days >= 0 {
		return fmt.Sprintf("close=%d;days=%d", t.close, t.days)
	}
	return fmt.Sprintf("close=%d;after=%d;pay=%d", t.close, t.after, t.pay)
}

func (t *terms) japanese() string {
	c := "月末"
	if t.close != 0 {
		c = fmt.Sprintf("%d日", t.close)
	}
	if t.days >= 0 {
		return fmt.Sprintf("%s締め%d日後払い", c, t.days)
	}
	p := "末"
	if t.pay != 0 {
		p = fmt.Sprintf("%d日", t.pay)
	}
	var a string
	if t.after <= 2 {
		a = []string{"当月", "翌月", "翌々月"}[t.after]
	} else {
		a = fmt.Sprintf("%dか月後の", t.after)
	}
	return fmt.Sprintf("%s締め%s%s払い", c, a, p)
}

func day31(v int) int {
	if v == 31 {
		return 0
	}
	return v
}

func specTerms(text string) *terms {
	spec := bz.ParseSpec(text, []string{"close", "after", "pay", "days"}, nil)
	closeV := int(bz.SpecInt(spec, "close", 0, 31, bz.Required))
	if spec.Has("days") {
		for _, k := range []string{"after", "pay"} {
			if spec.Has(k) {
				panic(bz.InvalidW(k, "不正な値です", CodeSpecKeyNotAllowed))
			}
		}
		return &terms{close: day31(closeV), days: int(bz.SpecInt(spec, "days", 1, siteDaysMax, bz.Required))}
	}
	after := int(bz.SpecInt(spec, "after", 0, 120, bz.Required))
	pay := int(bz.SpecInt(spec, "pay", 0, 31, bz.Required))
	return &terms{close: day31(closeV), after: after, pay: day31(pay), days: -1}
}

var paySuffix = []string{"", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"}

func inSuffix(s string) bool {
	for _, x := range paySuffix {
		if s == x {
			return true
		}
	}
	return false
}

// dayAt は 月末日・月末・末日・末・N日 を読む → (日・0 は月末, 次の位置, 読めたか)。
func dayAt(s []rune, i int) (int, int, bool) {
	for _, w := range []string{"月末日", "月末", "末日", "末"} {
		if hasAt(s, i, w) {
			return 0, i + len([]rune(w)), true
		}
	}
	if i < len(s) && isDig(s[i]) {
		n, j := digitsAt(s, i, 3)
		if j < len(s) && s[j] == '日' {
			if n < 1 || n > 31 {
				panic(bz.Invalid("日は 1〜31 です", CodeBadClosingDay))
			}
			return day31(n), j + 1, true
		}
	}
	return 0, 0, false
}

func phrasePay(s []rune, i, close, after int) *terms {
	pay, j, ok := dayAt(s, i)
	if !ok {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if !inSuffix(string(s[j:])) {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	return &terms{close: close, after: after, pay: pay, days: -1}
}

func phraseTerms(text string) *terms {
	s := []rune(strings.ReplaceAll(string(squash(text)), "〆", "締め"))
	if hasAt(s, 0, "毎月") {
		s = s[2:]
	}
	closeV, i, ok := dayAt(s, 0)
	if !ok {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	switch {
	case hasAt(s, i, "締め"):
		i += 2
	case hasAt(s, i, "締"):
		i++
	default:
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	// N日後払い・N日サイト
	if i < len(s) && isDig(s[i]) {
		n, j := digitsAt(s, i, 4)
		if j < len(s) && s[j] == '日' && (hasAt(s, j+1, "後") || hasAt(s, j+1, "サイト")) {
			if n < 1 || n > siteDaysMax {
				panic(bz.Invalid("日数は 1〜3650 です", CodeBadTermLength))
			}
			if hasAt(s, j+1, "後") {
				j += 2
			} else {
				j += 4
			}
			if !inSuffix(string(s[j:])) {
				panic(bz.ParseErr("読み取れません", CodeUnreadable))
			}
			return &terms{close: closeV, days: n}
		}
		if j < len(s) && strings.ContainsRune(kaChars, s[j]) && hasAt(s, j+1, "月後") {
			if n < 1 || n > 120 {
				panic(bz.Invalid("月数は 1〜120 です", CodeBadTermLength))
			}
			after := n
			i = j + 3
			if hasAt(s, i, "の") {
				i++
			}
			return phrasePay(s, i, closeV, after)
		}
	}
	for _, wa := range []struct {
		w string
		a int
	}{{"翌々月", 2}, {"翌翌月", 2}, {"翌月", 1}, {"当月", 0}} {
		if hasAt(s, i, wa.w) {
			return phrasePay(s, i+len([]rune(wa.w)), closeV, wa.a)
		}
	}
	panic(bz.ParseErr("読み取れません", CodeUnreadable))
}

// readTerms は締めと支払いの書き方（日本語か close=…;after=…;pay=… の spec）を読む。
func readTerms(text string) *terms {
	if strings.Contains(text, "=") {
		return specTerms(text)
	}
	return phraseTerms(text)
}

func needClose(c int) {
	if c < 0 || c > 31 {
		panic(bz.Invalid("締め日は 0〜31 です（0 と 31 は月末）", CodeBadClosingDay))
	}
}

// prevCloseNextDay は y 年 m 月の締めの期間の初日（前の月の締め日の翌日）。
func prevCloseNextDay(y, m, c int) int {
	if y == 1 && m == 1 {
		if c == 0 || c >= 31 {
			return 1
		}
		panic(bz.RangeErr("0001-01 より前の締め日は扱えません", dates.CodeDateOutOfRange))
	}
	py, pm := ymAdd(y, m, -1)
	return closeOf(py, pm, c) + 1
}

func payOrd(n int, t *terms) int {
	e := closingOrd(n, t.close)
	if t.days >= 0 {
		return chk(e + t.days)
	}
	y, m, _ := dc.FromOrd(e)
	y2, m2 := ymAdd(y, m, t.after)
	return closeOf(y2, m2, t.pay)
}

// needNaming は期間の始まりの月で名づけるのは締め日 0〜28 だけ。
func needNaming(c, naming int) {
	if naming == 1 && c > 28 {
		panic(bz.Invalid("期間の始まりの月で名づけるのは締め日 0〜28 だけです", CodeNamingClosingDay))
	}
}

func parseYM(s string) (int, int) { return bz.Must2(dc.ParseYM(s)) }

// TermsParse は締めと支払いの書き方を spec（close=20;after=1;pay=10）にする。
func TermsParse(text string) (r string, err error) {
	r, err = termsParseRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookTermsParse, text)
	}
	return
}

// termsParseRaw は TermsParse の本体（エラーの文に「見る引数」を付ける前）。
func termsParseRaw(text string) (r string, err error) {
	defer bz.Catch(&err)
	return readTerms(text).spec(), nil
}

// TermsFormat は書き方か spec を日本語の書き方（20日締め翌月10日払い）にする。
func TermsFormat(text string) (r string, err error) {
	r, err = termsFormatRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookTermsFormat, text)
	}
	return
}

// termsFormatRaw は TermsFormat の本体（エラーの文に「見る引数」を付ける前）。
func termsFormatRaw(text string) (r string, err error) {
	defer bz.Catch(&err)
	return readTerms(text).japanese(), nil
}

// TermsClosingDate は date を含む締めの期間の締め日。closingDay は 0〜31（0 と 31 は月末）。
func TermsClosingDate(date time.Time, closingDay int64) (r time.Time, err error) {
	r, err = termsClosingDateRaw(date, closingDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsClosingDate, date, closingDay)
	}
	return
}

// termsClosingDateRaw は TermsClosingDate の本体（エラーの文に「見る引数」を付ける前）。
func termsClosingDateRaw(date time.Time, closingDay int64) (r time.Time, err error) {
	defer bz.Catch(&err)
	c := closingArg(closingDay)
	return dateOf(closingOrd(ordOf(date), c)), nil
}

// closingArg は long の締め日を int にする（範囲の外は !INVALID）。
func closingArg(v int64) int {
	if v < 0 || v > 31 {
		panic(bz.Invalid("締め日は 0〜31 です（0 と 31 は月末）", CodeBadClosingDay))
	}
	return int(v)
}

// TermsClosingPeriod は date を含む締めの期間 [初日, 締め日]。
func TermsClosingPeriod(date time.Time, closingDay int64) (r []time.Time, err error) {
	r, err = termsClosingPeriodRaw(date, closingDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsClosingPeriod, date, closingDay)
	}
	return
}

// termsClosingPeriodRaw は TermsClosingPeriod の本体（エラーの文に「見る引数」を付ける前）。
func termsClosingPeriodRaw(date time.Time, closingDay int64) (r []time.Time, err error) {
	defer bz.Catch(&err)
	c := closingArg(closingDay)
	e := closingOrd(ordOf(date), c)
	y, m, _ := dc.FromOrd(e)
	return []time.Time{dateOf(prevCloseNextDay(y, m, c)), dateOf(e)}, nil
}

// TermsClosingDates は年月 from〜to（YYYY-MM）の月ごとの締め日の一覧。1,200 か月まで。
func TermsClosingDates(fromYM, toYM string, closingDay int) (r []time.Time, err error) {
	r, err = termsClosingDatesRaw(fromYM, toYM, closingDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsClosingDates, fromYM, toYM, closingDay)
	}
	return
}

// termsClosingDatesRaw は TermsClosingDates の本体（エラーの文に「見る引数」を付ける前）。
func termsClosingDatesRaw(fromYM, toYM string, closingDay int) (r []time.Time, err error) {
	defer bz.Catch(&err)
	ya, ma := parseYM(fromYM)
	yb, mb := parseYM(toYM)
	needClose(closingDay)
	cnt := (yb*12 + mb) - (ya*12 + ma) + 1
	if cnt > monthLimit {
		panic(bz.RangeErr("月の一覧は 1200 か月までです", CodeTooManyMonths))
	}
	out := []time.Time{}
	for k := 0; k < cnt; k++ {
		y, m := ymAdd(ya, ma, k)
		out = append(out, dateOf(closeOf(y, m, closingDay)))
	}
	return out, nil
}

// TermsFiscalMonth は date の月度（YYYY-MM）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）。
func TermsFiscalMonth(date time.Time, closingDay, naming int) (r string, err error) {
	r, err = termsFiscalMonthRaw(date, closingDay, naming)
	if err != nil {
		err = comcodes.Look(err, lookTermsFiscalMonth, date, closingDay, naming)
	}
	return
}

// termsFiscalMonthRaw は TermsFiscalMonth の本体（エラーの文に「見る引数」を付ける前）。
func termsFiscalMonthRaw(date time.Time, closingDay, naming int) (r string, err error) {
	defer bz.Catch(&err)
	needEnum(naming, 0, 1)
	needClose(closingDay)
	needNaming(closingDay, naming)
	y, m, _ := dc.FromOrd(closingOrd(ordOf(date), closingDay))
	if naming == 1 && closingDay != 0 {
		y, m = ymAdd(y, m, -1)
	}
	return dc.FmtYM(y, m), nil
}

// TermsFiscalMonthRange は月度 ym（YYYY-MM）の期間 [初日, 末日]。
func TermsFiscalMonthRange(ym string, closingDay, naming int) (r []time.Time, err error) {
	r, err = termsFiscalMonthRangeRaw(ym, closingDay, naming)
	if err != nil {
		err = comcodes.Look(err, lookTermsFiscalMonthRange, ym, closingDay, naming)
	}
	return
}

// termsFiscalMonthRangeRaw は TermsFiscalMonthRange の本体（エラーの文に「見る引数」を付ける前）。
func termsFiscalMonthRangeRaw(ym string, closingDay, naming int) (r []time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(naming, 0, 1)
	y, m := parseYM(ym)
	needClose(closingDay)
	needNaming(closingDay, naming)
	if naming == 1 && closingDay != 0 {
		y2, m2 := ymAdd(y, m, 1)
		return []time.Time{dateOf(closeOf(y, m, closingDay) + 1), dateOf(closeOf(y2, m2, closingDay))}, nil
	}
	return []time.Time{dateOf(prevCloseNextDay(y, m, closingDay)), dateOf(closeOf(y, m, closingDay))}, nil
}

// TermsPaymentDate は取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）。
func TermsPaymentDate(date time.Time, termsText, calendar string, adjust int) (r time.Time, err error) {
	r, err = termsPaymentDateRaw(date, termsText, calendar, adjust)
	if err != nil {
		err = comcodes.Look(err, lookTermsPaymentDate, date, termsText, calendar, adjust)
	}
	return
}

// termsPaymentDateRaw は TermsPaymentDate の本体（エラーの文に「見る引数」を付ける前）。
func termsPaymentDateRaw(date time.Time, termsText, calendar string, adjust int) (r time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(adjust, 0, 1, 2, 3, 4)
	t := readTerms(termsText)
	cal := parseCalendar(calendar)
	return dateOf(adjustDay(cal, payOrd(ordOf(date), t), adjust)), nil
}

// TermsPaymentDates は年月 from〜to の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで。
func TermsPaymentDates(fromYM, toYM, termsText, calendar string, adjust int) (r []time.Time, err error) {
	r, err = termsPaymentDatesRaw(fromYM, toYM, termsText, calendar, adjust)
	if err != nil {
		err = comcodes.Look(err, lookTermsPaymentDates, fromYM, toYM, termsText, calendar, adjust)
	}
	return
}

// termsPaymentDatesRaw は TermsPaymentDates の本体（エラーの文に「見る引数」を付ける前）。
func termsPaymentDatesRaw(fromYM, toYM, termsText, calendar string, adjust int) (r []time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(adjust, 0, 1, 2, 3, 4)
	ya, ma := parseYM(fromYM)
	yb, mb := parseYM(toYM)
	t := readTerms(termsText)
	cal := parseCalendar(calendar)
	cnt := (yb*12 + mb) - (ya*12 + ma) + 1
	if cnt > monthLimit {
		panic(bz.RangeErr("月の一覧は 1200 か月までです", CodeTooManyMonths))
	}
	out := []time.Time{}
	for k := 0; k < cnt; k++ {
		y, m := ymAdd(ya, ma, k)
		out = append(out, dateOf(adjustDay(cal, payOrd(closeOf(y, m, t.close), t), adjust)))
	}
	return out, nil
}

// TermsBillDueDate は手形のサイト（90日・3か月・90d・3m）の満期日。休みの日は adjust で寄せる。
func TermsBillDueDate(date time.Time, site, calendar string, adjust int) (r time.Time, err error) {
	r, err = termsBillDueDateRaw(date, site, calendar, adjust)
	if err != nil {
		err = comcodes.Look(err, lookTermsBillDueDate, date, site, calendar, adjust)
	}
	return
}

// termsBillDueDateRaw は TermsBillDueDate の本体（エラーの文に「見る引数」を付ける前）。
func termsBillDueDateRaw(date time.Time, site, calendar string, adjust int) (r time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(adjust, 0, 1, 2, 3, 4)
	s := squash(site)
	if len(s) == 0 {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	v, j := digitsAt(s, 0, 6)
	rest := string(s[j:])
	var kind byte
	switch rest {
	case "日", "d", "日間":
		kind = 'd'
	case "m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月":
		kind = 'm'
	default:
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if v < 1 {
		panic(bz.Invalid("サイトは 1 以上です", CodeBadTermLength))
	}
	cal := parseCalendar(calendar)
	base := ordOf(date)
	var d int
	if kind == 'd' {
		if v > siteDaysMax {
			panic(bz.RangeErr("日数は 3650 までです", CodeTermTooLong))
		}
		d = chk(base + v)
	} else {
		if v > siteMonthsMax {
			panic(bz.RangeErr("月数は 120 までです", CodeTermTooLong))
		}
		d = bz.Must(dc.AddMonthsOrd(base, v, 0))
	}
	return dateOf(adjustDay(cal, d, adjust)), nil
}
