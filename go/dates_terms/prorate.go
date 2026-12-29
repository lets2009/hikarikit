package datesterms

import (
	"time"

	"mileage-techno.com/hikarikit/bizcore/bz"
	dc "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

func prorateArgs(amount int64, a, b int) (y, m, da, db int) {
	if amount < 0 {
		panic(bz.Invalid("金額が負です", CodeNegativeAmount))
	}
	if amount > amountMaxProra {
		panic(bz.RangeErr("金額は 10^12 までです", CodeAmountTooLarge))
	}
	if a > b {
		panic(bz.Invalid("開始が終了より後です", dc.CodeEndBeforeStart))
	}
	ya, ma, da, _ := fromOrd4(a)
	yb, mb, db, _ := fromOrd4(b)
	if ya != yb || ma != mb {
		panic(bz.Invalid("開始と終了は同じ月です", CodeNotSameMonth))
	}
	return ya, ma, da, db
}

func fromOrd4(n int) (int, int, int, int) {
	y, m, d := dc.FromOrd(n)
	return y, m, d, 0
}

// Prorate は月額 amount を fromDate〜toDate の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
// 月の初日から末日までなら amount そのまま。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
func Prorate(amount int64, fromDate, toDate time.Time, basis, mode int) (r int64, err error) {
	r, err = prorateRaw(amount, fromDate, toDate, basis, mode)
	if err != nil {
		err = comcodes.Look(err, lookTermsProrate, amount, fromDate, toDate, basis, mode)
	}
	return
}

// prorateRaw は Prorate の本体（エラーの文に「見る引数」を付ける前）。
func prorateRaw(amount int64, fromDate, toDate time.Time, basis, mode int) (r int64, err error) {
	defer bz.Catch(&err)
	needEnum(basis, 0, 1)
	needEnum(mode, 0, 1, 2, 3)
	a, b := ordOf(fromDate), ordOf(toDate)
	y, m, da, db := prorateArgs(amount, a, b)
	dm := dc.Dim(y, m)
	if da == 1 && db == dm {
		return amount, nil
	}
	days := int64(b - a + 1)
	if basis == 0 {
		return bz.RoundDiv(amount*days, int64(dm), mode), nil
	}
	// 同じ月の中なので、30 日を超えるのは月全体（上で返した）のときだけ。
	return bz.RoundDiv(amount*days, 30, mode), nil
}

// ProrateBusiness は月額 amount を営業日の数で日割りする（その月の営業日のうち fromDate〜toDate にある日数 ÷ その月の営業日数）。
func ProrateBusiness(amount int64, fromDate, toDate time.Time, calendar string, mode int) (r int64, err error) {
	r, err = prorateBusinessRaw(amount, fromDate, toDate, calendar, mode)
	if err != nil {
		err = comcodes.Look(err, lookTermsProrateBusiness, amount, fromDate, toDate, calendar, mode)
	}
	return
}

// prorateBusinessRaw は ProrateBusiness の本体（エラーの文に「見る引数」を付ける前）。
func prorateBusinessRaw(amount int64, fromDate, toDate time.Time, calendar string, mode int) (r int64, err error) {
	defer bz.Catch(&err)
	needEnum(mode, 0, 1, 2, 3)
	a, b := ordOf(fromDate), ordOf(toDate)
	y, m, _, _ := prorateArgs(amount, a, b)
	cal := parseCalendar(calendar)
	first := dc.ToOrd(y, m, 1)
	last := dc.ToOrd(y, m, dc.Dim(y, m))
	den := int64(0)
	for n := first; n <= last; n++ {
		if isBD(cal, n) {
			den++
		}
	}
	if den == 0 {
		panic(bz.Invalid("その月に営業日がありません", CodeNoBusinessDayInMonth))
	}
	num := int64(0)
	for n := a; n <= b; n++ {
		if isBD(cal, n) {
			num++
		}
	}
	return bz.RoundDiv(amount*num, den, mode), nil
}
