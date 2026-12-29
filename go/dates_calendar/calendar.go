package datescalendar

import (
	"fmt"
	"sort"
	"strings"
	"sync"
	"time"

	"mileage-techno.com/hikarikit/dates"
	cal "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// adjust の寄せ方（既存の dates.Adjust と同じ番号）。
const (
	AdjustNone       = 0
	AdjustNext       = 1
	AdjustPrev       = 2
	AdjustNextOrPrev = 3 // 翌営業日（月をまたぐなら前営業日）
	AdjustPrevOrNext = 4 // 前営業日（月をまたぐなら翌営業日）
)

// CalendarError はカレンダーの定義の誤り（INVALID）。Where に場所（yearly:2 や weekly など）が入る（無ければ nil）。
// 実行役の取り決めでは !INVALID@yearly:2 と書く。
type CalendarError struct {
	Message string
	Where   *string
	Code    string
}

// Error はエラーの文。番号があれば、文の先頭に「[HK-DCAL-0001] 」が付いている。
func (e *CalendarError) Error() string { return e.Message }

// ErrorCode はエラー番号（一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *CalendarError) ErrorCode() string { return e.Code }

// KindName は種類の名前（常に INVALID）。
func (e *CalendarError) KindName() string { return "INVALID" }

func invalidAt(where *string, code string) error {
	msg := "カレンダーの定義が不正です"
	if where != nil && *where != "" {
		msg += "（" + *where + "）"
	}
	if code != "" {
		msg = "[" + code + "] " + msg
	}
	return &CalendarError{Message: msg, Where: where, Code: code}
}

func at(s string) *string { return &s }

func invalidHere(code string) error { return invalidAt(nil, code) }

const ws = " \t\r\n　"

var (
	calWd    = []string{"mon", "tue", "wed", "thu", "fri", "sat", "sun"}
	calNames = []string{"base", "weekly", "nth", "yearly", "holiday", "dates", "work"}
	calBases = []string{"none", "std", "bank", "gov"}
)

type nthItem struct{ n, w int }
type mdRange struct{ a, b int } // 100 * 月 + 日
type ordRange struct{ a, b int }

// calDef は読み込んだカレンダーの定義。
type calDef struct {
	base        string
	weekly      map[int]bool
	nth         []nthItem
	yearly      []mdRange
	holiday     string
	dates       []ordRange
	work        []ordRange
	text        string
	usesHoliday bool
}

func indexOf(list []string, s string) int {
	for i, x := range list {
		if x == s {
			return i
		}
	}
	return -1
}

func items(value string) []string {
	if value == "" {
		return nil
	}
	return strings.Split(value, ",")
}

func parseMD(t, name string, idx int) (int, error) {
	if len(t) != 5 || t[2] != '-' || !cal.IsDig(t[:2]) || !cal.IsDig(t[3:]) {
		return 0, invalidAt(at(fmt.Sprintf("%s:%d", name, idx)), CodeBadYearlyItem)
	}
	m, d := cal.Atoi(t[:2]), cal.Atoi(t[3:])
	if m < 1 || m > 12 || d < 1 || d > cal.Dim(2000, m) { // 2/29 は書いてよい（うるう年だけ休み）
		return 0, invalidAt(at(fmt.Sprintf("%s:%d", name, idx)), CodeBadYearlyItem)
	}
	return m*100 + d, nil
}

func parseDateItem(t, name string, idx int) (ordRange, error) {
	parts := strings.Split(t, "..")
	where := at(fmt.Sprintf("%s:%d", name, idx))
	if len(parts) > 2 {
		return ordRange{}, invalidAt(where, CodeBadDateItem)
	}
	a, err := cal.ParseISO(parts[0])
	if err != nil {
		return ordRange{}, invalidAt(where, CodeBadDateItem)
	}
	b := a
	if len(parts) == 2 {
		if b, err = cal.ParseISO(parts[1]); err != nil {
			return ordRange{}, invalidAt(where, CodeBadDateItem)
		}
	}
	if a > b {
		return ordRange{}, invalidAt(where, CodeBadDateItem)
	}
	return ordRange{a, b}, nil
}

func fmtMD(v int) string { return fmt.Sprintf("%02d-%02d", v/100, v%100) }

// parseCalendarUncached はカレンダーの定義を読む。決め: 空の区切り（末尾の `;` など）は無視。`名前` だけで `=` が無いものは
// INVALID@名前。値が空の `weekly=` などの並びは「なし」、`base=`・`holiday=` は INVALID@名前。
func parseCalendarUncached(text string) (*calDef, error) {
	c := &calDef{base: "none", weekly: map[int]bool{}, holiday: "none"}
	var sb strings.Builder
	for _, r := range text {
		if !strings.ContainsRune(ws, r) {
			sb.WriteRune(r)
		}
	}
	seen := map[string]bool{}
	for _, seg := range strings.Split(sb.String(), ";") {
		if seg == "" {
			continue
		}
		name, value, hasEq := seg, "", false
		if i := strings.Index(seg, "="); i >= 0 {
			name, value, hasEq = seg[:i], seg[i+1:], true
		}
		if indexOf(calNames, name) < 0 || seen[name] {
			return nil, invalidAt(at(name), CodeUnknownOrDuplicateName)
		}
		seen[name] = true
		if !hasEq {
			return nil, invalidAt(at(name), CodeMissingEquals)
		}
		switch name {
		case "base":
			if indexOf(calBases, value) < 0 {
				return nil, invalidAt(at(name), CodeBadBaseOrHoliday)
			}
			c.base = value
		case "holiday":
			if value != "jp" && value != "none" {
				return nil, invalidAt(at(name), CodeBadBaseOrHoliday)
			}
			c.holiday = value
		case "weekly":
			for i, t := range items(value) {
				k := indexOf(calWd, t)
				if k < 0 {
					return nil, invalidAt(at(fmt.Sprintf("weekly:%d", i+1)), CodeBadWeeklyOrNth)
				}
				c.weekly[k+1] = true
			}
		case "nth":
			got := map[nthItem]bool{}
			for i, t := range items(value) {
				w, head := "", ""
				if len(t) >= 3 {
					w, head = t[len(t)-3:], t[:len(t)-3]
				} else {
					w, head = t, ""
				}
				k := indexOf(calWd, w)
				if k < 0 || (head != "1" && head != "2" && head != "3" && head != "4" && head != "5" &&
					head != "-1" && head != "-2" && head != "-3" && head != "-4" && head != "-5") {
					return nil, invalidAt(at(fmt.Sprintf("nth:%d", i+1)), CodeBadWeeklyOrNth)
				}
				n := int(head[len(head)-1] - '0')
				if head[0] == '-' {
					n = -n
				}
				got[nthItem{n, k + 1}] = true
			}
			for k := range got {
				c.nth = append(c.nth, k)
			}
			sort.Slice(c.nth, func(i, j int) bool {
				if c.nth[i].w != c.nth[j].w {
					return c.nth[i].w < c.nth[j].w
				}
				return c.nth[i].n < c.nth[j].n
			})
		case "yearly":
			got := map[mdRange]bool{}
			for i, t := range items(value) {
				parts := strings.Split(t, "..")
				if len(parts) > 2 {
					return nil, invalidAt(at(fmt.Sprintf("yearly:%d", i+1)), CodeBadYearlyItem)
				}
				a, err := parseMD(parts[0], "yearly", i+1)
				if err != nil {
					return nil, err
				}
				b := a
				if len(parts) == 2 {
					if b, err = parseMD(parts[1], "yearly", i+1); err != nil {
						return nil, err
					}
				}
				got[mdRange{a, b}] = true
			}
			for k := range got {
				c.yearly = append(c.yearly, k)
			}
			sort.Slice(c.yearly, func(i, j int) bool {
				if c.yearly[i].a != c.yearly[j].a {
					return c.yearly[i].a < c.yearly[j].a
				}
				return c.yearly[i].b < c.yearly[j].b
			})
		default: // dates / work
			got := map[ordRange]bool{}
			for i, t := range items(value) {
				r, err := parseDateItem(t, name, i+1)
				if err != nil {
					return nil, err
				}
				got[r] = true
			}
			var list []ordRange
			for k := range got {
				list = append(list, k)
			}
			sort.Slice(list, func(i, j int) bool {
				if list[i].a != list[j].a {
					return list[i].a < list[j].a
				}
				return list[i].b < list[j].b
			})
			if name == "dates" {
				c.dates = list
			} else {
				c.work = list
			}
		}
	}
	c.usesHoliday = c.base != "none" || c.holiday == "jp"
	// 決まった形
	var parts []string
	if seen["base"] {
		parts = append(parts, "base="+c.base)
	}
	if len(c.weekly) > 0 {
		var ws []string
		for w := 1; w <= 7; w++ {
			if c.weekly[w] {
				ws = append(ws, calWd[w-1])
			}
		}
		parts = append(parts, "weekly="+strings.Join(ws, ","))
	}
	if len(c.nth) > 0 {
		var ns []string
		for _, x := range c.nth {
			ns = append(ns, fmt.Sprintf("%d%s", x.n, calWd[x.w-1]))
		}
		parts = append(parts, "nth="+strings.Join(ns, ","))
	}
	if len(c.yearly) > 0 {
		var ys []string
		for _, x := range c.yearly {
			if x.a == x.b {
				ys = append(ys, fmtMD(x.a))
			} else {
				ys = append(ys, fmtMD(x.a)+".."+fmtMD(x.b))
			}
		}
		parts = append(parts, "yearly="+strings.Join(ys, ","))
	}
	if seen["holiday"] {
		parts = append(parts, "holiday="+c.holiday)
	}
	for _, nm := range []string{"dates", "work"} {
		v := c.dates
		if nm == "work" {
			v = c.work
		}
		if len(v) > 0 {
			var ds []string
			for _, x := range v {
				if x.a == x.b {
					ds = append(ds, cal.FmtDate(x.a))
				} else {
					ds = append(ds, cal.FmtDate(x.a)+".."+cal.FmtDate(x.b))
				}
			}
			parts = append(parts, nm+"="+strings.Join(ds, ","))
		}
	}
	c.text = strings.Join(parts, ";")
	return c, nil
}

var (
	calMu    sync.Mutex
	calCache = map[string]*calDef{}
)

// parseCalendar は定義を読む（同じ定義の読み直しを避ける小さな入れ物つき）。
func parseCalendar(text string) (*calDef, error) {
	calMu.Lock()
	c, ok := calCache[text]
	calMu.Unlock()
	if ok {
		return c, nil
	}
	c, err := parseCalendarUncached(text)
	if err != nil {
		return nil, err
	}
	calMu.Lock()
	if len(calCache) >= 256 {
		calCache = map[string]*calDef{}
	}
	calCache[text] = c
	calMu.Unlock()
	return c, nil
}

func inRanges(n int, rs []ordRange) bool {
	for _, r := range rs {
		if r.a <= n && n <= r.b {
			return true
		}
	}
	return false
}

// closedReason は休みの理由。営業日なら ""。
func (c *calDef) closedReason(n int) (string, error) {
	if inRanges(n, c.work) {
		return "", nil // 決め: work に当たれば祝日の範囲も見ずに営業日
	}
	y, m, d := cal.FromOrd(n)
	if c.usesHoliday && (y < cal.HolMin || y > cal.HolMax) {
		return "", cal.RangeErr("日付が範囲外です", dates.CodeHolidayYearOutOfRange)
	}
	w := cal.IsoWd(n)
	if c.base != "none" {
		if w == 6 {
			return "土曜", nil
		}
		if w == 7 {
			return "日曜", nil
		}
	}
	if c.usesHoliday {
		h, ok, _ := cal.HolidayName(n) // 年は上で 1955〜2099 に確かめ済み
		if ok {
			return h, nil
		}
	}
	if c.base == "bank" && ((m == 12 && d == 31) || (m == 1 && d <= 3)) {
		return "年末年始", nil
	}
	if c.base == "gov" && ((m == 12 && d >= 29) || (m == 1 && d <= 3)) {
		return "年末年始", nil
	}
	if c.weekly[w] {
		return "毎週", nil
	}
	if len(c.nth) > 0 {
		k := (d-1)/7 + 1
		back := (cal.Dim(y, m)-d)/7 + 1
		for _, x := range c.nth {
			if x.w == w && (k == x.n || back == -x.n) {
				switch {
				case x.n > 0:
					return fmt.Sprintf("第%d%s曜", x.n, cal.WdKanjiAt(w-1)), nil
				case x.n == -1:
					return "最終" + cal.WdKanjiAt(w-1) + "曜", nil
				}
				return fmt.Sprintf("後ろから第%d%s曜", -x.n, cal.WdKanjiAt(w-1)), nil
			}
		}
	}
	md := m*100 + d
	for _, r := range c.yearly {
		if r.a <= r.b {
			if r.a <= md && md <= r.b {
				return "毎年", nil
			}
		} else if md >= r.a || md <= r.b {
			return "毎年", nil
		}
	}
	if inRanges(n, c.dates) {
		return "指定日", nil
	}
	return "", nil
}

func (c *calDef) isBD(n int) (bool, error) {
	r, err := c.closedReason(n)
	return r == "", err
}

// step は n の次（direction=1）か前（-1）の営業日。ListLimit 日探して無ければ RANGE。
func (c *calDef) step(n, direction int) (int, error) {
	x := n
	for i := 0; i < cal.ListLimit; i++ {
		x += direction
		if x < cal.MinOrd || x > cal.MaxOrd {
			return 0, cal.RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
		}
		ok, err := c.isBD(x)
		if err != nil {
			return 0, err
		}
		if ok {
			return x, nil
		}
	}
	return 0, cal.RangeErr("営業日が見つかりません", CodeNoBusinessDayInLimit)
}

func dateOrd(d time.Time) (int, error) { return cal.OrdChecked(d) }

func dateBack(n int, err error) (time.Time, error) {
	if err != nil {
		return time.Time{}, err
	}
	return cal.DateOf(n)
}

// Normalize は定義を検査して決まった形に並べ直す。誤りは *CalendarError（Where に場所）。
func Normalize(calendar string) (string, error) {
	r0, err := normalizeRaw(calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarNormalize, calendar)
	}
	return r0, err
}

// normalizeRaw は Normalize の本体（エラーの文に「見る引数」を付ける前）。
func normalizeRaw(calendar string) (string, error) {
	c, err := parseCalendar(calendar)
	if err != nil {
		return "", err
	}
	return c.text, nil
}

// IsBusinessDay は営業日か。
func IsBusinessDay(date time.Time, calendar string) (bool, error) {
	r0, err := isBusinessDayRaw(date, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarIsBusinessDay, date, calendar)
	}
	return r0, err
}

// isBusinessDayRaw は IsBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func isBusinessDayRaw(date time.Time, calendar string) (bool, error) {
	n, err := dateOrd(date)
	if err != nil {
		return false, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return false, err
	}
	return c.isBD(n)
}

// ClosedReason は休みの理由（土曜・日曜・祝日の名前・年末年始・毎週・第n○曜・毎年・指定日）。営業日なら ok=false。
func ClosedReason(date time.Time, calendar string) (reason string, ok bool, err error) {
	reason, ok, err = closedReasonRaw(date, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarClosedReason, date, calendar)
	}
	return
}

// closedReasonRaw は ClosedReason の本体（エラーの文に「見る引数」を付ける前）。
func closedReasonRaw(date time.Time, calendar string) (reason string, ok bool, err error) {
	n, err := dateOrd(date)
	if err != nil {
		return "", false, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return "", false, err
	}
	r, err := c.closedReason(n)
	if err != nil {
		return "", false, err
	}
	return r, r != "", nil
}

// NextBusinessDay はその日より後の最初の営業日。
func NextBusinessDay(date time.Time, calendar string) (time.Time, error) {
	r0, err := nextBusinessDayRaw(date, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarNextBusinessDay, date, calendar)
	}
	return r0, err
}

// nextBusinessDayRaw は NextBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func nextBusinessDayRaw(date time.Time, calendar string) (time.Time, error) {
	n, err := dateOrd(date)
	if err != nil {
		return time.Time{}, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	return dateBack(c.step(n, 1))
}

// PrevBusinessDay はその日より前の最初の営業日。
func PrevBusinessDay(date time.Time, calendar string) (time.Time, error) {
	r0, err := prevBusinessDayRaw(date, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarPrevBusinessDay, date, calendar)
	}
	return r0, err
}

// prevBusinessDayRaw は PrevBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func prevBusinessDayRaw(date time.Time, calendar string) (time.Time, error) {
	n, err := dateOrd(date)
	if err != nil {
		return time.Time{}, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	return dateBack(c.step(n, -1))
}

// AddBusinessDays は k 営業日後（起点は数えない。k=0 は起点のまま、負なら前）。
func AddBusinessDays(date time.Time, k int, calendar string) (time.Time, error) {
	r0, err := addBusinessDaysRaw(date, k, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarAddBusinessDays, date, k, calendar)
	}
	return r0, err
}

// addBusinessDaysRaw は AddBusinessDays の本体（エラーの文に「見る引数」を付ける前）。
func addBusinessDaysRaw(date time.Time, k int, calendar string) (time.Time, error) {
	n, err := dateOrd(date)
	if err != nil {
		return time.Time{}, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	s, cnt := 1, k
	if k < 0 {
		s, cnt = -1, -k
	}
	for i := 0; i < cnt; i++ {
		if n, err = c.step(n, s); err != nil {
			return time.Time{}, err
		}
	}
	return cal.DateOf(n)
}

// Adjust は営業日に寄せる（mode は Adjust〜 の定数。外は INVALID）。
func Adjust(date time.Time, mode int, calendar string) (time.Time, error) {
	r0, err := adjustRaw(date, mode, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarAdjust, date, mode, calendar)
	}
	return r0, err
}

// adjustRaw は Adjust の本体（エラーの文に「見る引数」を付ける前）。
func adjustRaw(date time.Time, mode int, calendar string) (time.Time, error) {
	n, err := dateOrd(date)
	if err != nil {
		return time.Time{}, err
	}
	if mode < 0 || mode > 4 {
		return time.Time{}, invalidHere(comcodes.CodeBadEnum) // 列挙の番号の誤りは、定義の誤りより先
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	if mode == 0 {
		return cal.DateOf(n)
	}
	ok, err := c.isBD(n)
	if err != nil {
		return time.Time{}, err
	}
	if ok {
		return cal.DateOf(n)
	}
	if mode == 1 {
		return dateBack(c.step(n, 1))
	}
	if mode == 2 {
		return dateBack(c.step(n, -1))
	}
	y, m, _ := cal.FromOrd(n)
	same := func(x int) bool { y2, m2, _ := cal.FromOrd(x); return y2 == y && m2 == m }
	if mode == 3 {
		f, err := c.step(n, 1)
		if err != nil {
			return time.Time{}, err
		}
		if same(f) {
			return cal.DateOf(f)
		}
		return dateBack(c.step(n, -1))
	}
	p, err := c.step(n, -1)
	if err != nil {
		return time.Time{}, err
	}
	if same(p) {
		return cal.DateOf(p)
	}
	return dateBack(c.step(n, 1))
}

// CountBusinessDays は両端を含む営業日数。from が後なら負。
func CountBusinessDays(from, to time.Time, calendar string) (int, error) {
	r0, err := countBusinessDaysRaw(from, to, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarCountBusinessDays, from, to, calendar)
	}
	return r0, err
}

// countBusinessDaysRaw は CountBusinessDays の本体（エラーの文に「見る引数」を付ける前）。
func countBusinessDaysRaw(from, to time.Time, calendar string) (int, error) {
	a, err := dateOrd(from)
	if err != nil {
		return 0, err
	}
	b, err := dateOrd(to)
	if err != nil {
		return 0, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return 0, err
	}
	sign := 1
	if a > b {
		a, b, sign = b, a, -1
	}
	cnt := 0
	for n := a; n <= b; n++ {
		ok, err := c.isBD(n)
		if err != nil {
			return 0, err
		}
		if ok {
			cnt++
		}
	}
	return cnt * sign, nil
}

// ListBusinessDays は両端を含む営業日の一覧。3,700 個を超えると RANGE。
func ListBusinessDays(from, to time.Time, calendar string) ([]time.Time, error) {
	r0, err := listBusinessDaysRaw(from, to, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarListBusinessDays, from, to, calendar)
	}
	return r0, err
}

// listBusinessDaysRaw は ListBusinessDays の本体（エラーの文に「見る引数」を付ける前）。
func listBusinessDaysRaw(from, to time.Time, calendar string) ([]time.Time, error) {
	a, err := dateOrd(from)
	if err != nil {
		return nil, err
	}
	b, err := dateOrd(to)
	if err != nil {
		return nil, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return nil, err
	}
	out := []time.Time{}
	for n := a; n <= b; n++ {
		ok, err := c.isBD(n)
		if err != nil {
			return nil, err
		}
		if ok {
			d, _ := cal.DateOf(n) // n は dateOrd が確かめた範囲の中
			out = append(out, d)
			if len(out) > cal.ListLimit {
				return nil, cal.RangeErr("一覧が 3,700 個を超えます", cal.CodeListTooLong)
			}
		}
	}
	return out, nil
}

// ListClosedDays は休みの日と理由の表 [[YYYY-MM-DD, 理由], ...]。3,700 行を超えると RANGE。
func ListClosedDays(from, to time.Time, calendar string) ([][]string, error) {
	r0, err := listClosedDaysRaw(from, to, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarListClosedDays, from, to, calendar)
	}
	return r0, err
}

// listClosedDaysRaw は ListClosedDays の本体（エラーの文に「見る引数」を付ける前）。
func listClosedDaysRaw(from, to time.Time, calendar string) ([][]string, error) {
	a, err := dateOrd(from)
	if err != nil {
		return nil, err
	}
	b, err := dateOrd(to)
	if err != nil {
		return nil, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return nil, err
	}
	out := [][]string{}
	for n := a; n <= b; n++ {
		r, err := c.closedReason(n)
		if err != nil {
			return nil, err
		}
		if r != "" {
			out = append(out, []string{cal.FmtDate(n), r})
			if len(out) > cal.ListLimit {
				return nil, cal.RangeErr("一覧が 3,700 個を超えます", cal.CodeListTooLong)
			}
		}
	}
	return out, nil
}

func monthRange(y, m int) (int, int, error) {
	if err := cal.NeedMonth(m); err != nil {
		return 0, 0, err
	}
	if err := cal.NeedYear(y); err != nil {
		return 0, 0, err
	}
	first := cal.ToOrd(y, m, 1)
	return first, first + cal.Dim(y, m) - 1, nil
}

// BusinessDaysInMonth はその月の営業日数。
func BusinessDaysInMonth(year, month int, calendar string) (int, error) {
	r0, err := businessDaysInMonthRaw(year, month, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarBusinessDaysInMonth, year, month, calendar)
	}
	return r0, err
}

// businessDaysInMonthRaw は BusinessDaysInMonth の本体（エラーの文に「見る引数」を付ける前）。
func businessDaysInMonthRaw(year, month int, calendar string) (int, error) {
	c, err := parseCalendar(calendar)
	if err != nil {
		return 0, err
	}
	a, b, err := monthRange(year, month)
	if err != nil {
		return 0, err
	}
	cnt := 0
	for n := a; n <= b; n++ {
		ok, err := c.isBD(n)
		if err != nil {
			return 0, err
		}
		if ok {
			cnt++
		}
	}
	return cnt, nil
}

func (c *calDef) nthBD(y, m, k int) (int, error) {
	if k == 0 {
		return 0, invalidHere(dates.CodeBadNthOrMonth)
	}
	a, b, err := monthRange(y, m)
	if err != nil {
		return 0, err
	}
	want := k
	step, n := 1, a
	if k < 0 {
		want, step, n = -k, -1, b
	}
	cnt := 0
	for ; n >= a && n <= b; n += step {
		ok, err := c.isBD(n)
		if err != nil {
			return 0, err
		}
		if ok {
			cnt++
			if cnt == want {
				return n, nil
			}
		}
	}
	return 0, invalidHere(dates.CodeNotEnoughBusinessDays)
}

// NthBusinessDay は月の n 番目の営業日（1 は月初、-1 は月末）。無ければ INVALID。
func NthBusinessDay(year, month, n int, calendar string) (time.Time, error) {
	r0, err := nthBusinessDayRaw(year, month, n, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarNthBusinessDay, year, month, n, calendar)
	}
	return r0, err
}

// nthBusinessDayRaw は NthBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func nthBusinessDayRaw(year, month, n int, calendar string) (time.Time, error) {
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	return dateBack(c.nthBD(year, month, n))
}

// LastBusinessDay は月の最後の営業日。
func LastBusinessDay(year, month int, calendar string) (time.Time, error) {
	r0, err := lastBusinessDayRaw(year, month, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarLastBusinessDay, year, month, calendar)
	}
	return r0, err
}

// lastBusinessDayRaw は LastBusinessDay の本体（エラーの文に「見る引数」を付ける前）。
func lastBusinessDayRaw(year, month int, calendar string) (time.Time, error) {
	c, err := parseCalendar(calendar)
	if err != nil {
		return time.Time{}, err
	}
	return dateBack(c.nthBD(year, month, -1))
}

// ---- 祝日の一覧（1955〜2099 年だけ。外は RANGE）

func holRows(a, b int) ([][]string, error) {
	rows := [][]string{}
	for n := a; n <= b; n++ {
		h, ok, _ := cal.HolidayName(n) // 呼ぶ側が年を 1955〜2099 に確かめ済み
		if ok {
			rows = append(rows, []string{cal.FmtDate(n), h})
			if len(rows) > cal.ListLimit {
				return nil, cal.RangeErr("一覧が 3,700 個を超えます", cal.CodeListTooLong)
			}
		}
	}
	return rows, nil
}

// ListYear はその年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む）。
func ListYear(year int) ([][]string, error) {
	r0, err := listYearRaw(year)
	if err != nil {
		err = comcodes.Look(err, lookHolidaysListYear, year)
	}
	return r0, err
}

// listYearRaw は ListYear の本体（エラーの文に「見る引数」を付ける前）。
func listYearRaw(year int) ([][]string, error) {
	if year < cal.HolMin || year > cal.HolMax {
		return nil, cal.RangeErr("日付が範囲外です", dates.CodeHolidayYearOutOfRange)
	}
	return holRows(cal.ToOrd(year, 1, 1), cal.ToOrd(year, 12, 31))
}

// ListRange は期間の祝日の表。
func ListRange(from, to time.Time) ([][]string, error) {
	r0, err := listRangeRaw(from, to)
	if err != nil {
		err = comcodes.Look(err, lookHolidaysListRange, from, to)
	}
	return r0, err
}

// listRangeRaw は ListRange の本体（エラーの文に「見る引数」を付ける前）。
func listRangeRaw(from, to time.Time) ([][]string, error) {
	a, err := dateOrd(from)
	if err != nil {
		return nil, err
	}
	b, err := dateOrd(to)
	if err != nil {
		return nil, err
	}
	for _, n := range []int{a, b} {
		y, _, _ := cal.FromOrd(n)
		if y < cal.HolMin || y > cal.HolMax {
			return nil, cal.RangeErr("日付が範囲外です", dates.CodeHolidayYearOutOfRange)
		}
	}
	return holRows(a, b)
}

// NextHoliday はその日より後の最初の祝日 [YYYY-MM-DD, 名前]。2099 年を超えるなら RANGE。
func NextHoliday(date time.Time) ([]string, error) {
	r0, err := nextHolidayRaw(date)
	if err != nil {
		err = comcodes.Look(err, lookHolidaysNextHoliday, date)
	}
	return r0, err
}

// nextHolidayRaw は NextHoliday の本体（エラーの文に「見る引数」を付ける前）。
func nextHolidayRaw(date time.Time) ([]string, error) {
	n, err := dateOrd(date)
	if err != nil {
		return nil, err
	}
	y, _, _ := cal.FromOrd(n)
	if y < cal.HolMin || y > cal.HolMax {
		return nil, cal.RangeErr("日付が範囲外です", dates.CodeHolidayYearOutOfRange)
	}
	last := cal.ToOrd(cal.HolMax, 12, 31)
	for c := n + 1; c <= last; c++ {
		h, ok, _ := cal.HolidayName(c) // c は 2099 年以下
		if ok {
			return []string{cal.FmtDate(c), h}, nil
		}
	}
	return nil, cal.RangeErr("日付が範囲外です", dates.CodeHolidayYearOutOfRange)
}

// ---- 営業時間

type period struct{ s, e int }

func hm(t string, allow24 bool, code string) (int, error) {
	if len(t) != 5 || t[2] != ':' || !cal.IsDig(t[:2]) || !cal.IsDig(t[3:]) {
		return 0, invalidHere(code)
	}
	h, mi := cal.Atoi(t[:2]), cal.Atoi(t[3:])
	if mi > 59 || h > 24 || (h == 24 && (mi != 0 || !allow24)) {
		return 0, invalidHere(code)
	}
	return h*60 + mi, nil
}

// parseHours は営業時間の定義 `09:00-12:00,13:00-18:00` → 時間帯（0 時からの分）。誤りは INVALID。
// 決め: 空白は許さない。時間帯が接している（09:00-12:00,12:00-13:00）のは可。
func parseHours(text string) ([]period, error) {
	if text == "" {
		return nil, invalidHere(CodeBadHours)
	}
	var out []period
	for _, part := range strings.Split(text, ",") {
		if len(part) != 11 || part[5] != '-' {
			return nil, invalidHere(CodeBadHours)
		}
		a, err := hm(part[:5], false, CodeBadHours)
		if err != nil {
			return nil, err
		}
		b, err := hm(part[6:], true, CodeBadHours)
		if err != nil {
			return nil, err
		}
		if a >= b || (len(out) > 0 && a < out[len(out)-1].e) {
			return nil, invalidHere(CodeBadHours)
		}
		out = append(out, period{a, b})
	}
	return out, nil
}

// parseDT は `YYYY-MM-DD HH:MM` → (通日, 0 時からの分)。形の誤りは INVALID。
func parseDT(s string) (int, int, error) {
	r := []rune(s) // 長さはコードポイントで数える（手本と同じ。全角の数字が入っても番号がずれない）
	if len(r) != 16 || r[10] != ' ' {
		return 0, 0, invalidHere(CodeBadDatetime)
	}
	n, err := cal.ParseISO(string(r[:10]))
	if err != nil {
		return 0, 0, err
	}
	t, err := hm(string(r[11:]), false, CodeBadDatetime)
	return n, t, err
}

func fmtDT(n, t int) (string, error) {
	if t >= 1440 {
		n, t = n+1, t-1440
		if err := cal.Chk(n); err != nil {
			return "", err
		}
	}
	return fmt.Sprintf("%s %02d:%02d", cal.FmtDate(n), t/60, t%60), nil
}

// AddBusinessMinutes は営業時間だけを数えて minutes 分後の日時（YYYY-MM-DD HH:MM）。
// hours は 09:00-12:00,13:00-18:00 の形。24:00 は終わりの時刻にだけ書ける。
func AddBusinessMinutes(datetime string, minutes int, hours, calendar string) (string, error) {
	r0, err := addBusinessMinutesRaw(datetime, minutes, hours, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarAddBusinessMinutes, datetime, minutes, hours, calendar)
	}
	return r0, err
}

// addBusinessMinutesRaw は AddBusinessMinutes の本体（エラーの文に「見る引数」を付ける前）。
func addBusinessMinutesRaw(datetime string, minutes int, hours, calendar string) (string, error) {
	n, t, err := parseDT(datetime)
	if err != nil {
		return "", err
	}
	if minutes < 0 {
		return "", invalidHere(CodeNegativeMinutes)
	}
	periods, err := parseHours(hours)
	if err != nil {
		return "", err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return "", err
	}
	day := n
	ok, err := c.isBD(day)
	if err != nil {
		return "", err
	}
	if !ok {
		if day, err = c.step(day, 1); err != nil {
			return "", err
		}
		t = 0
	}
	remaining := minutes
	for {
		for _, p := range periods {
			if p.e <= t {
				continue // もう終わった時間帯
			}
			start := p.s
			if t > start {
				start = t
			}
			if remaining <= p.e-start {
				return fmtDT(day, start+remaining)
			}
			remaining -= p.e - start
		}
		if day, err = c.step(day, 1); err != nil {
			return "", err
		}
		t = 0
	}
}

// BusinessMinutesBetween は 2 つの日時の間の営業時間（分）。from が後なら負。
func BusinessMinutesBetween(fromDT, toDT, hours, calendar string) (int, error) {
	r0, err := businessMinutesBetweenRaw(fromDT, toDT, hours, calendar)
	if err != nil {
		err = comcodes.Look(err, lookCalendarBusinessMinutesBetween, fromDT, toDT, hours, calendar)
	}
	return r0, err
}

// businessMinutesBetweenRaw は BusinessMinutesBetween の本体（エラーの文に「見る引数」を付ける前）。
func businessMinutesBetweenRaw(fromDT, toDT, hours, calendar string) (int, error) {
	an, at, err := parseDT(fromDT)
	if err != nil {
		return 0, err
	}
	bn, bt, err := parseDT(toDT)
	if err != nil {
		return 0, err
	}
	periods, err := parseHours(hours)
	if err != nil {
		return 0, err
	}
	c, err := parseCalendar(calendar)
	if err != nil {
		return 0, err
	}
	sign := 1
	if an > bn || (an == bn && at > bt) {
		an, at, bn, bt, sign = bn, bt, an, at, -1
	}
	total := 0
	for n := an; n <= bn; n++ {
		ok, err := c.isBD(n)
		if err != nil {
			return 0, err
		}
		if !ok {
			continue
		}
		lo, hi := 0, 1440
		if n == an {
			lo = at
		}
		if n == bn {
			hi = bt
		}
		for _, p := range periods {
			e, s := p.e, p.s
			if hi < e {
				e = hi
			}
			if lo > s {
				s = lo
			}
			if e > s {
				total += e - s
			}
		}
	}
	return total * sign, nil
}
