package datesterms

import (
	"sort"
	"time"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/dates"
	dc "mileage-techno.com/hikarikit/dates_calc"
	cc "mileage-techno.com/hikarikit/dates_calendar"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

var (
	recCommon = []string{"type", "include", "adjust"}
	recKeys   = map[string][]string{
		"daily":       {"interval"},
		"weekly":      {"interval", "weekday"},
		"monthly_day": {"interval", "day", "short"},
		"monthly_end": {"interval"},
		"monthly_nth": {"interval", "nth", "weekday"},
		"monthly_bd":  {"interval", "nth"},
		"yearly":      {"interval", "month", "day", "short"},
	}
	recIntervalMax = map[string]int64{"daily": 3700, "weekly": 520, "monthly_day": 120, "monthly_end": 120,
		"monthly_nth": 120, "monthly_bd": 120, "yearly": 100}
	wdNames = []string{"mon", "tue", "wed", "thu", "fri", "sat", "sun"}
)

const (
	recScanLimit = 200000
	recBack      = 62     // 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか
	recBDBudget  = 300000 // カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）
)

type rule struct {
	typ      string
	interval int
	include  int
	adjust   int
	short    string
	weekdays []int // weekly（1〜7 の昇順）
	weekday  int   // monthly_nth
	day      int
	nth      int
	month    int
}

func inStrings(xs []string, s string) bool {
	for _, x := range xs {
		if x == s {
			return true
		}
	}
	return false
}

func wdIndex(s string) int {
	for i, w := range wdNames {
		if w == s {
			return i
		}
	}
	return -1
}

func parseRule(text string) *rule {
	allowed := map[string]bool{}
	for _, c := range recCommon {
		allowed[c] = true
	}
	for _, ks := range recKeys {
		for _, k := range ks {
			allowed[k] = true
		}
	}
	names := make([]string, 0, len(allowed))
	for k := range allowed {
		names = append(names, k)
	}
	sort.Strings(names)
	spec := bz.ParseSpec(text, names, nil)
	typ, ok := spec["type"]
	if !ok || recKeys[typ] == nil {
		panic(bz.InvalidW("type", "不正な値です", CodeBadRule))
	}
	for _, k := range bizcoreOrder(text) {
		if !inStrings(recCommon, k) && !inStrings(recKeys[typ], k) {
			panic(bz.InvalidW(k, "不正な値です", CodeSpecKeyNotAllowed))
		}
	}
	r := &rule{typ: typ}
	r.interval = int(bz.SpecInt(spec, "interval", 1, recIntervalMax[typ], 1))
	r.include = int(bz.SpecInt(spec, "include", 0, 1, 0))
	r.adjust = int(bz.SpecInt(spec, "adjust", 0, 4, 0))
	if inStrings(recKeys[typ], "short") {
		sh, has := spec["short"]
		if !has {
			sh = "clip"
		}
		if sh != "clip" && sh != "skip" {
			panic(bz.InvalidW("short", "不正な値です", CodeBadRule))
		}
		r.short = sh
	}
	switch typ {
	case "weekly":
		w, has := spec["weekday"]
		if !has {
			panic(bz.InvalidW("weekday", "不正な値です", CodeBadRule))
		}
		seen := map[int]bool{}
		for _, t := range splitComma(w) {
			i := wdIndex(t)
			if i < 0 {
				panic(bz.InvalidW("weekday", "不正な値です", CodeBadRule))
			}
			seen[i+1] = true
		}
		for d := range seen {
			r.weekdays = append(r.weekdays, d)
		}
		sort.Ints(r.weekdays)
	case "monthly_day":
		r.day = int(bz.SpecInt(spec, "day", 1, 31, bz.Required))
	case "monthly_nth":
		nth := int(bz.SpecInt(spec, "nth", -5, 5, bz.Required))
		if nth == 0 {
			panic(bz.InvalidW("nth", "不正な値です", CodeBadRule))
		}
		r.nth = nth
		i := wdIndex(spec["weekday"])
		if _, has := spec["weekday"]; !has || i < 0 {
			panic(bz.InvalidW("weekday", "不正な値です", CodeBadRule))
		}
		r.weekday = i + 1
	case "monthly_bd":
		nth := int(bz.SpecInt(spec, "nth", -23, 23, bz.Required))
		if nth == 0 {
			panic(bz.InvalidW("nth", "不正な値です", CodeBadRule))
		}
		r.nth = nth
	case "yearly":
		r.month = int(bz.SpecInt(spec, "month", 1, 12, bz.Required))
		r.day = int(bz.SpecInt(spec, "day", 1, 31, bz.Required))
		if r.day > dc.Dim(2000, r.month) {
			panic(bz.InvalidW("day", "不正な値です", CodeBadRule))
		}
	}
	return r
}

func splitComma(s string) []string {
	var out []string
	cur := ""
	for _, c := range s {
		if c == ',' {
			out = append(out, cur)
			cur = ""
		} else {
			cur += string(c)
		}
	}
	return append(out, cur)
}

// budget はカレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）。
type budget struct {
	cal *cc.Cal
	n   int
}

func (b *budget) bd(d int) bool {
	b.n++
	if b.n > recBDBudget {
		panic(bz.RangeErr("カレンダーを調べる回数が多すぎます", CodeSearchTooWide))
	}
	return isBD(b.cal, d)
}

func (b *budget) step(d, dir int) int {
	c := d
	for i := 0; i < dc.ListLimit; i++ {
		c += dir
		if c < dc.MinOrd || c > dc.MaxOrd {
			panic(bz.RangeErr("範囲の外です", dates.CodeDateOutOfRange))
		}
		if b.bd(c) {
			return c
		}
	}
	panic(bz.RangeErr("範囲の外です", cc.CodeNoBusinessDayInLimit))
}

func (b *budget) adjust(d, mode int) int {
	if mode == 0 || b.bd(d) {
		return d
	}
	if mode == 1 {
		return b.step(d, 1)
	}
	if mode == 2 {
		return b.step(d, -1)
	}
	y, m, _ := dc.FromOrd(d)
	same := func(x int) bool { a, c, _ := dc.FromOrd(x); return a == y && c == m }
	if mode == 3 {
		f := b.step(d, 1)
		if same(f) {
			return f
		}
		return b.step(d, -1)
	}
	p := b.step(d, -1)
	if same(p) {
		return p
	}
	return b.step(d, 1)
}

// nthBD は y 年 m 月の第 k 営業日（k<0 は後ろから）。その月に無ければ ok=false（Python では INVALID の日付エラー）。
func (b *budget) nthBD(y, m, k int) (int, bool) {
	bz.Check(dc.NeedMonth(m))
	bz.Check(dc.NeedYear(y))
	first := dc.ToOrd(y, m, 1)
	dm := dc.Dim(y, m)
	want := k
	if want < 0 {
		want = -want
	}
	c := 0
	for i := 0; i < dm; i++ {
		d := first + i
		if k < 0 {
			d = first + dm - 1 - i
		}
		if b.bd(d) {
			c++
			if c == want {
				return d, true
			}
		}
	}
	return 0, false
}

func maxInt(a, b int) int {
	if a > b {
		return a
	}
	return b
}

// candidates は anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に yield へ渡す。9999-12-31 を超えたら終わり。
// yield が false を返したら止める。
func candidates(r *rule, anchor, lo int, b *budget, yield func(c int) bool) {
	typ, itv := r.typ, r.interval
	scans := 0
	switch typ {
	case "daily":
		k := maxInt(0, -dc.FloorDiv(anchor-lo, itv))
		for {
			c := anchor + k*itv
			if c > dc.MaxOrd {
				return
			}
			if !yield(c) {
				return
			}
			k++
		}
	case "weekly":
		w0 := anchor - (dc.IsoWd(anchor) - 1)
		stp := 7 * itv
		k := maxInt(0, dc.FloorDiv(lo-w0, stp))
		for {
			base := w0 + k*stp
			if base > dc.MaxOrd {
				return
			}
			for _, wd := range r.weekdays {
				c := base + wd - 1
				if c >= anchor && c >= lo {
					if c > dc.MaxOrd {
						return
					}
					if !yield(c) {
						return
					}
				}
			}
			k++
		}
	}
	ay, am, _ := dc.FromOrd(anchor)
	if typ == "yearly" {
		ly, _, _ := dc.FromOrd(lo)
		k := maxInt(0, dc.FloorDiv(ly-ay, itv))
		for {
			y := ay + k*itv
			if y > 9999 {
				return
			}
			scans++
			if scans > recScanLimit {
				panic(bz.RangeErr("探す範囲が広すぎます", CodeSearchTooWide))
			}
			mo, d := r.month, r.day
			c := -1
			if d <= dc.Dim(y, mo) {
				c = dc.ToOrd(y, mo, d)
			} else if r.short == "clip" {
				c = dc.ToOrd(y, mo, dc.Dim(y, mo))
			}
			if c >= 0 && c >= anchor && c >= lo {
				if !yield(c) {
					return
				}
			}
			k++
		}
	}
	idx0 := ay*12 + am - 1
	ly, lm, _ := dc.FromOrd(lo)
	k := maxInt(0, dc.FloorDiv(ly*12+lm-1-idx0, itv))
	for {
		y, m := dc.FloorDiv(idx0+k*itv, 12), dc.FloorMod(idx0+k*itv, 12)+1
		if y > 9999 {
			return
		}
		scans++
		if scans > recScanLimit {
			panic(bz.RangeErr("探す範囲が広すぎます", CodeSearchTooWide))
		}
		dm := dc.Dim(y, m)
		c := -1
		switch typ {
		case "monthly_day":
			if r.day <= dm {
				c = dc.ToOrd(y, m, r.day)
			} else if r.short == "clip" {
				c = dc.ToOrd(y, m, dm)
			}
		case "monthly_end":
			c = dc.ToOrd(y, m, dm)
		case "monthly_nth":
			nth, wd := r.nth, r.weekday
			var day int
			if nth > 0 {
				first := dc.ToOrd(y, m, 1)
				day = 1 + dc.FloorMod(wd-dc.IsoWd(first), 7) + (nth-1)*7
			} else {
				last := dc.ToOrd(y, m, dm)
				day = dm - dc.FloorMod(dc.IsoWd(last)-wd, 7) - (-nth-1)*7
			}
			if day >= 1 && day <= dm {
				c = dc.ToOrd(y, m, day)
			}
		default: // monthly_bd
			if d, ok := b.nthBD(y, m, r.nth); ok {
				c = d
			}
		}
		if c >= 0 && c >= anchor && c >= lo {
			if !yield(c) {
				return
			}
		}
		k++
	}
}

// RecurNext は規則 rule（type=monthly_nth;nth=2;weekday=tue など）の予定を、起点 anchor から数えて from より後（include=1 ならその日も）の
// n 件（1〜3700）返す。休みの日の寄せ方は規則の adjust。9999-12-31 までに n 件なければ !RANGE。
func RecurNext(ruleText string, anchor, from time.Time, n int, calendar string) (r []time.Time, err error) {
	r, err = recurNextRaw(ruleText, anchor, from, n, calendar)
	if err != nil {
		err = comcodes.Look(err, lookTermsRecurNext, ruleText, anchor, from, n, calendar)
	}
	return
}

// recurNextRaw は RecurNext の本体（エラーの文に「見る引数」を付ける前）。
func recurNextRaw(ruleText string, anchor, from time.Time, n int, calendar string) (r []time.Time, err error) {
	defer bz.Catch(&err)
	rl := parseRule(ruleText)
	if n < 1 {
		panic(bz.Invalid("個数は 1 以上です", CodeBadCount))
	}
	if n > listLimit {
		panic(bz.RangeErr("個数は 3700 までです", bizcore.CodeTooManyItems))
	}
	b := &budget{cal: parseCalendar(calendar)}
	a, f := ordOf(anchor), ordOf(from)
	inc := 1
	if rl.include != 0 {
		inc = 0
	}
	lo := maxInt(a, f+inc)
	rawLo := maxInt(a, lo-recBack)
	out := []time.Time{}
	last := 0
	done := false
	candidates(rl, a, rawLo, b, func(c int) bool {
		adj := b.adjust(c, rl.adjust)
		if adj <= last {
			return true
		}
		last = adj
		if adj >= lo {
			out = append(out, dateOf(adj))
			if len(out) == n {
				done = true
				return false
			}
		}
		return true
	})
	if done {
		return out, nil
	}
	panic(bz.RangeErr("予定が 9999-12-31 までに足りません", dates.CodeDateOutOfRange))
}
