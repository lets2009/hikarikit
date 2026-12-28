package datesterms

import (
	"strings"
	"time"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	dc "mileage-techno.com/hikarikit/dates_calc"
	cc "mileage-techno.com/hikarikit/dates_calendar"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	listLimit      = 3700    // 一覧の要素の上限
	monthLimit     = 1200    // 月の一覧の上限（100 年）
	renewLimit     = 10000   // 更新の回数の上限
	termMonthsMax  = 12000   // 期間の上限（1,000 年）
	termDaysMax    = 3660000 // 期間の上限（日）
	siteDaysMax    = 3650
	siteMonthsMax  = 120
	kaChars        = "かヶケカヵ箇"
	wsChars        = " \t\r\n"
	amountMaxProra = int64(1000000000000)
)

// squash は全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形。
func squash(text string) []rune {
	var out []rune
	for _, c := range bizcore.FullwidthASCIIToHalf(text) {
		if !strings.ContainsRune(wsChars, c) {
			out = append(out, c)
		}
	}
	return out
}

func isDig(c rune) bool { return c >= '0' && c <= '9' }

// hasAt は s の i から w が始まるか（Python の str.startswith(w, i)）。
func hasAt(s []rune, i int, w string) bool {
	wr := []rune(w)
	if i < 0 || i+len(wr) > len(s) {
		return false
	}
	for k, c := range wr {
		if s[i+k] != c {
			return false
		}
	}
	return true
}

// digitsAt は s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは !PARSE。
func digitsAt(s []rune, i, maxlen int) (int, int) {
	j := i
	for j < len(s) && isDig(s[j]) {
		j++
	}
	if j == i || j-i > maxlen {
		panic(bz.ParseErr("読み取れません", CodeUnreadable))
	}
	n := 0
	for _, c := range s[i:j] {
		n = n*10 + int(c-'0')
	}
	return n, j
}

// closeOf は y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日。
func closeOf(y, m, c int) int {
	dm := dc.Dim(y, m)
	if c == 0 || c >= dm {
		return dc.ToOrd(y, m, dm)
	}
	return dc.ToOrd(y, m, c)
}

func ymAdd(y, m, k int) (int, int) { return bz.Must2(dc.YmAdd(y, m, k)) }

func chk(n int) int {
	bz.Check(dc.Chk(n))
	return n
}

// closingOrd は n 日を含む締めの期間の締め日（通日）。
func closingOrd(n, c int) int {
	y, m, _ := dc.FromOrd(n)
	e := closeOf(y, m, c)
	if n <= e {
		return e
	}
	y2, m2 := ymAdd(y, m, 1)
	return closeOf(y2, m2, c)
}

// needEnum は列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）。
func needEnum(value int, allowed ...int) {
	for _, a := range allowed {
		if a == value {
			return
		}
	}
	panic(bz.Invalid("番号が不正です", comcodes.CodeBadEnum))
}

func isBD(cal *cc.Cal, n int) bool { return bz.Must(cal.IsBD(n)) }

func step(cal *cc.Cal, n, dir int) int { return bz.Must(cal.Step(n, dir)) }

// adjustDay は休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
// 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）。
func adjustDay(cal *cc.Cal, n, mode int) int {
	if mode == 0 || isBD(cal, n) {
		return n
	}
	if mode == 1 {
		return step(cal, n, 1)
	}
	if mode == 2 {
		return step(cal, n, -1)
	}
	y, m, _ := dc.FromOrd(n)
	same := func(x int) bool { a, b, _ := dc.FromOrd(x); return a == y && b == m }
	if mode == 3 {
		f := step(cal, n, 1)
		if same(f) {
			return f
		}
		return step(cal, n, -1)
	}
	p := step(cal, n, -1)
	if same(p) {
		return p
	}
	return step(cal, n, 1)
}

func parseCalendar(text string) *cc.Cal { return bz.Must(cc.ParseCalendar(text)) }

func dateOf(n int) time.Time { return bz.Must(dc.DateOf(n)) }

func ordOf(t time.Time) int { return dc.OrdOf(t) }

func bizcoreOrder(text string) []string { return bizcore.SpecOrder(text) }
