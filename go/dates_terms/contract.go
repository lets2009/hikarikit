package datesterms

import (
	"strings"
	"time"

	"mileage-techno.com/hikarikit/bizcore/bz"
	dc "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// parsePeriod は 90日・90d・3か月・3m・1年・1年6か月・2週間・1週間3日 など → ('m' か 'd', 数)。
// 月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID。
func parsePeriod(text string) (byte, int) {
	s := squash(text)
	if len(s) == 0 {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	i := 0
	months, days := -1, -1
	lastRank := map[byte]int{'m': -1, 'd': -1}
	for i < len(s) {
		if !isDig(s[i]) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		v, j := digitsAt(s, i, 7)
		if j >= len(s) {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		var grp byte
		var rank, mult int
		switch {
		case s[j] == '年' || s[j] == 'y':
			grp, rank, mult, j = 'm', 0, 12, j+1
		case strings.ContainsRune(kaChars, s[j]) && hasAt(s, j+1, "月"):
			grp, rank, mult, j = 'm', 1, 1, j+2
		case s[j] == '月' || s[j] == 'm':
			grp, rank, mult, j = 'm', 1, 1, j+1
		case hasAt(s, j, "週間"):
			grp, rank, mult, j = 'd', 0, 7, j+2
		case s[j] == '週' || s[j] == 'w':
			grp, rank, mult, j = 'd', 0, 7, j+1
		case s[j] == '日' || s[j] == 'd':
			grp, rank, mult, j = 'd', 1, 1, j+1
		default:
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		if rank <= lastRank[grp] {
			panic(bz.ParseErr("読み取れません", CodeUnreadable))
		}
		lastRank[grp] = rank
		if j < len(s) && s[j] == '間' && !(rank == 0 && grp == 'd') {
			j++
		}
		if grp == 'm' {
			if months < 0 {
				months = 0
			}
			months += v * mult
		} else {
			if days < 0 {
				days = 0
			}
			days += v * mult
		}
		i = j
	}
	if months >= 0 && days >= 0 {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	if months >= 0 {
		if months == 0 {
			panic(bz.Invalid("期間が 0 です", CodeBadTermLength))
		}
		if months > termMonthsMax {
			panic(bz.RangeErr("期間が長すぎます", CodeTermTooLong))
		}
		return 'm', months
	}
	if days == 0 {
		panic(bz.Invalid("期間が 0 です", CodeBadTermLength))
	}
	if days > termDaysMax {
		panic(bz.RangeErr("期間が長すぎます", CodeTermTooLong))
	}
	return 'd', days
}

// periodEnd は base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
// 民法 143 条: 月は応当日の前日、応当日がなければその月の末日。
func periodEnd(base int, kind byte, n int) int {
	if kind == 'd' {
		return chk(base + n - 1)
	}
	y, m, d := dc.FromOrd(base)
	y2, m2 := ymAdd(y, m, n)
	if d <= dc.Dim(y2, m2) {
		return dc.ToOrd(y2, m2, d) - 1
	}
	return dc.ToOrd(y2, m2, dc.Dim(y2, m2))
}

// firstBase は期間の起算日（初日を入れるなら開始日、入れないなら翌日）。
func firstBase(start, firstDay int) int {
	if firstDay == 0 {
		return start
	}
	return chk(start + 1)
}

// ContractEnd は開始日 start から期間 term の契約が満了する日。firstDay（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
func ContractEnd(start time.Time, term string, firstDay int) (r time.Time, err error) {
	r, err = contractEndRaw(start, term, firstDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsContractEnd, start, term, firstDay)
	}
	return
}

// contractEndRaw は ContractEnd の本体（エラーの文に「見る引数」を付ける前）。
func contractEndRaw(start time.Time, term string, firstDay int) (r time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(firstDay, 0, 1)
	kind, n := parsePeriod(term)
	return dateOf(periodEnd(firstBase(ordOf(start), firstDay), kind, n)), nil
}

// WarrantyEnd は引渡日 delivery の翌日から数えた保証期間の満了日。
func WarrantyEnd(delivery time.Time, term string) (r time.Time, err error) {
	r, err = warrantyEndRaw(delivery, term)
	if err != nil {
		err = comcodes.Look(err, lookTermsWarrantyEnd, delivery, term)
	}
	return
}

// warrantyEndRaw は WarrantyEnd の本体（エラーの文に「見る引数」を付ける前）。
func warrantyEndRaw(delivery time.Time, term string) (r time.Time, err error) {
	defer bz.Catch(&err)
	kind, n := parsePeriod(term)
	return dateOf(periodEnd(chk(ordOf(delivery)+1), kind, n)), nil
}

// RenewalEnd は更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）。
func RenewalEnd(start time.Time, term string, n, firstDay int) (r time.Time, err error) {
	r, err = renewalEndRaw(start, term, n, firstDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsRenewalEnd, start, term, n, firstDay)
	}
	return
}

// renewalEndRaw は RenewalEnd の本体（エラーの文に「見る引数」を付ける前）。
func renewalEndRaw(start time.Time, term string, n, firstDay int) (r time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(firstDay, 0, 1)
	kind, k := parsePeriod(term)
	if n < 0 {
		panic(bz.Invalid("更新の回数が負です", CodeBadCount))
	}
	if n > renewLimit {
		panic(bz.RangeErr("更新の回数は 10000 までです", CodeTooManyRenewals))
	}
	e := periodEnd(firstBase(ordOf(start), firstDay), kind, k)
	for i := 0; i < n; i++ {
		e = periodEnd(chk(e+1), kind, k)
	}
	return dateOf(e), nil
}

// CurrentTerm は日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID。
func CurrentTerm(start time.Time, term string, on time.Time, firstDay int) (r []time.Time, err error) {
	r, err = currentTermRaw(start, term, on, firstDay)
	if err != nil {
		err = comcodes.Look(err, lookTermsCurrentTerm, start, term, on, firstDay)
	}
	return
}

// currentTermRaw は CurrentTerm の本体（エラーの文に「見る引数」を付ける前）。
func currentTermRaw(start time.Time, term string, on time.Time, firstDay int) (r []time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(firstDay, 0, 1)
	kind, k := parsePeriod(term)
	s, o := ordOf(start), ordOf(on)
	base := firstBase(s, firstDay)
	if o < s {
		panic(bz.Invalid("調べる日が開始日より前です", CodeOnBeforeStart))
	}
	frm, e := s, periodEnd(base, kind, k)
	cnt := 0
	for e < o {
		frm = chk(e + 1)
		e = periodEnd(frm, kind, k)
		cnt++
		if cnt > renewLimit {
			panic(bz.RangeErr("更新の回数が 10000 を超えます", CodeTooManyRenewals))
		}
	}
	return []time.Time{dateOf(frm), dateOf(e)}, nil
}

// NoticeDeadline は基準の日 base（満了日など）から notice（60日・3か月）さかのぼった通知の期限。
// endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
func NoticeDeadline(base time.Time, notice string, endMode int, calendar string, adjust int) (r time.Time, err error) {
	r, err = noticeDeadlineRaw(base, notice, endMode, calendar, adjust)
	if err != nil {
		err = comcodes.Look(err, lookTermsNoticeDeadline, base, notice, endMode, calendar, adjust)
	}
	return
}

// noticeDeadlineRaw は NoticeDeadline の本体（エラーの文に「見る引数」を付ける前）。
func noticeDeadlineRaw(base time.Time, notice string, endMode int, calendar string, adjust int) (r time.Time, err error) {
	defer bz.Catch(&err)
	needEnum(endMode, 0, 1, 2)
	needEnum(adjust, 0, 1, 2, 3, 4)
	kind, n := parsePeriod(notice)
	cal := parseCalendar(calendar)
	b := ordOf(base)
	var d int
	if kind == 'd' {
		d = chk(b - n)
	} else {
		d = bz.Must(dc.AddMonthsOrd(b, -n, endMode))
	}
	return dateOf(adjustDay(cal, d, adjust)), nil
}

// PeriodEnd は base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。内部 API（kintai が使う。
// 失敗は panic(error) で投げるので、呼ぶ側が bz.Catch で受ける）。
func PeriodEnd(base int, kind byte, n int) int { return periodEnd(base, kind, n) }
