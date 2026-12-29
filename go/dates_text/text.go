package datestext

import (
	"fmt"
	"strings"
	"time"

	"mileage-techno.com/hikarikit/dates"
	cal "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// format_range の書式。
const (
	RangeSeireki      = 0 // 2026年4月1日〜2027年3月31日
	RangeSeirekiShort = 1 // 2026年4月1日〜30日（同じ年・月を省く）
	RangeWareki       = 2 // 令和8年4月1日〜令和9年3月31日
	RangeWarekiShort  = 3
)

// format_year_month の書式。
const (
	YMSeireki  = 0 // 2026年12月
	YMWareki   = 1 // 令和8年12月
	YMAbbr     = 2 // R8.12
	YMAbbrZero = 3 // R08.12
)

const (
	kpos  = "〇一二三四五六七八九"
	kall  = kpos + "十百千"
	huge  = 100_000_000 // 読んだ数の上限（これ以上は同じ扱い。32 ビットの int でもあふれない大きさ）
	bigYr = 10_000_000  // これより大きい元号の年は、通日を計算せずに判定する
)

var (
	kposR = []rune(kpos)
	kallR = []rune(kall)
)

func isWS(c rune) bool {
	return c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　'
}

func norm(text string) []rune {
	rs := []rune(text)
	for i, c := range rs {
		if c >= 0xFF01 && c <= 0xFF5E {
			rs[i] = c - 0xFEE0
		}
	}
	return rs
}

func stripWS(s []rune) []rune {
	i, j := 0, len(s)
	for i < j && isWS(s[i]) {
		i++
	}
	for j > i && isWS(s[j-1]) {
		j--
	}
	return s[i:j]
}

func isDigit(c rune) bool { return c >= '0' && c <= '9' }

func inRunes(c rune, set []rune) bool {
	for _, x := range set {
		if x == c {
			return true
		}
	}
	return false
}

func kposIndex(c rune) int {
	for i, x := range kposR {
		if x == c {
			return i
		}
	}
	return -1
}

func isAllDigits(s []rune) bool {
	if len(s) == 0 {
		return false
	}
	for _, c := range s {
		if !isDigit(c) {
			return false
		}
	}
	return true
}

func atoiR(s []rune) int {
	n := 0
	for _, c := range s {
		n = n*10 + int(c-'0')
		if n > huge {
			n = huge
		}
	}
	return n
}

func atoiMod400(s []rune) int {
	m := 0
	for _, c := range s {
		m = (m*10 + int(c-'0')) % 400
	}
	return m
}

func hasPrefixAt(s []rune, i int, p string) bool {
	pr := []rune(p)
	if i < 0 || i+len(pr) > len(s) {
		return false
	}
	for k, c := range pr {
		if s[i+k] != c {
			return false
		}
	}
	return true
}

func lowerASCII(r []rune) string {
	b := make([]rune, len(r))
	for i, c := range r {
		if c >= 'A' && c <= 'Z' {
			c += 'a' - 'A'
		}
		b[i] = c
	}
	return string(b)
}

// weekdayToken は曜日の書き方（月・月曜日・Mon・Monday）→ ISO の曜日。違えば 0。
func weekdayToken(tok []rune) int {
	wd := []rune(cal.WdKanji)
	if len(tok) == 1 {
		for i, c := range wd {
			if tok[0] == c {
				return i + 1
			}
		}
	}
	if len(tok) == 3 && tok[1] == '曜' && tok[2] == '日' {
		for i, c := range wd {
			if tok[0] == c {
				return i + 1
			}
		}
	}
	low := lowerASCII(tok)
	for i := 0; i < 7; i++ {
		if low == strings.ToLower(cal.WdEn3[i]) || low == strings.ToLower(cal.WdEn[i]) {
			return i + 1
		}
	}
	return 0
}

// squeezeWS は語と語の間の空白を取り除く。数字の途中（`20 26`）に空白があれば PARSE。
func squeezeWS(s []rune) ([]rune, error) {
	out := make([]rune, 0, len(s))
	for i, c := range s {
		if isWS(c) {
			// 呼ぶ側が stripWS で前後の空白を取っている（曜日を除いたあとも取る）ので、空白の前後には必ず字がある。
			a := s[i-1]
			j := i + 1
			for isWS(s[j]) {
				j++
			}
			if (isDigit(a) || inRunes(a, kallR)) && (isDigit(s[j]) || inRunes(s[j], kallR)) {
				return nil, cal.ParseErr("読み取れません", CodeUnreadable)
			}
			continue
		}
		out = append(out, c)
	}
	return out, nil
}

// stripWeekday は末尾の曜日を取り除く。(残り, ISO の曜日。無ければ 0)。
// 決め: `(月)` `(月曜日)` `(Mon)` `(Monday)` のかっこつきと、かっこなしの `月曜日` だけ。
func stripWeekday(s []rune) ([]rune, int) {
	if n := len(s); n > 0 && s[n-1] == ')' {
		i := -1
		for k := n - 1; k >= 0; k-- {
			if s[k] == '(' {
				i = k
				break
			}
		}
		if i >= 0 {
			if w := weekdayToken(s[i+1 : n-1]); w != 0 {
				return stripWS(s[:i]), w
			}
		}
	}
	n := len(s)
	if n >= 3 && s[n-2] == '曜' && s[n-1] == '日' {
		for i, c := range []rune(cal.WdKanji) {
			if s[n-3] == c {
				return stripWS(s[:n-3]), i + 1
			}
		}
	}
	return s, 0
}

// numForm は数の形。
type numForm struct {
	kind   byte // 'a' 半角・'p' 漢数字の並べ書き・'l' 漢数字の位取り
	n      int  // 半角と並べ書きは桁数
	hasSen bool // 位取りで千があるか
}

// num は読んだ数。
type num struct {
	kind   byte // 'a' か 'k'
	val    int
	mod400 int // 値を 400 で割った余り（値が上限で丸められても、うるう年の判定ができるように）
	form   numForm
	next   int
}

func kanjiValue(tok []rune) (int, int, numForm, bool) {
	allPos := true
	for _, c := range tok {
		if kposIndex(c) < 0 {
			allPos = false
			break
		}
	}
	if allPos {
		v, m := 0, 0
		for _, c := range tok {
			v = v*10 + kposIndex(c)
			if v > huge {
				v = huge
			}
			m = (m*10 + kposIndex(c)) % 400
		}
		return v, m, numForm{kind: 'p', n: len(tok)}, true
	}
	pos, total, hasSen := 0, 0, false
	units := []struct {
		c    rune
		mult int
	}{{'千', 1000}, {'百', 100}, {'十', 10}}
	for _, u := range units {
		if pos+1 < len(tok) && kposIndex(tok[pos]) >= 1 && tok[pos+1] == u.c {
			total += kposIndex(tok[pos]) * u.mult
			pos += 2
			hasSen = hasSen || u.c == '千'
		} else if pos < len(tok) && tok[pos] == u.c {
			total += u.mult
			pos++
			hasSen = hasSen || u.c == '千'
		}
	}
	if pos < len(tok) && kposIndex(tok[pos]) >= 1 {
		total += kposIndex(tok[pos])
		pos++
	}
	if pos != len(tok) {
		return 0, 0, numForm{}, false
	}
	return total, total % 400, numForm{kind: 'l', hasSen: hasSen}, true
}

// readNum は数を読む。数でなければ nil。漢数字の文法違反は PARSE。
func readNum(s []rune, i int) (*num, error) {
	if i >= len(s) {
		return nil, nil
	}
	c := s[i]
	if isDigit(c) {
		j := i
		for j < len(s) && isDigit(s[j]) {
			j++
		}
		return &num{'a', atoiR(s[i:j]), atoiMod400(s[i:j]), numForm{kind: 'a', n: j - i}, j}, nil
	}
	if inRunes(c, kallR) {
		j := i
		for j < len(s) && inRunes(s[j], kallR) {
			j++
		}
		v, m, f, ok := kanjiValue(s[i:j])
		if !ok {
			return nil, cal.ParseErr("読み取れません", CodeUnreadable)
		}
		return &num{'k', v, m, f, j}, nil
	}
	return nil, nil
}

// readEraPrefix は元号の書き出し。(元号の番号, 読んだ長さ)。無ければ (-1, 0)。
func readEraPrefix(s []rune) (int, int) {
	for i, e := range cal.Eras {
		if hasPrefixAt(s, 0, e.Name) {
			return i, 2
		}
	}
	for i, e := range cal.Eras {
		if hasPrefixAt(s, 0, e.Short) {
			return i, 1
		}
	}
	if len(s) > 0 && ((s[0] >= 'A' && s[0] <= 'Z') || (s[0] >= 'a' && s[0] <= 'z')) {
		u := s[0]
		if u >= 'a' && u <= 'z' {
			u -= 'a' - 'A'
		}
		for i, e := range cal.Eras {
			if string(u) == e.Abbr {
				return i, 1
			}
		}
	}
	return -1, 0
}

// gregYearOK は西暦の年の書き方: 半角は 4 桁、漢数字は 〇 の並べ書き 4 文字か千の位がある位取り。
func gregYearOK(t *num) bool {
	if t.kind == 'a' {
		return t.form.n == 4
	}
	return (t.form.kind == 'p' && t.form.n == 4) || (t.form.kind == 'l' && t.form.hasSen)
}

func parseErr() error { return cal.ParseErr("読み取れません", CodeUnreadable) }

// scanned は書き方を読んだだけの結果（意味の検査はしない）。day は年月のとき -1。
type scanned struct {
	era        int // 元号の番号。西暦なら -1
	year       int
	month, day int
	yearMod    int // 年の値を 400 で割った余り（年が上限で丸められたときのうるう年の判定用）
}

func scan(s []rune, withDay bool) (scanned, error) {
	if withDay && len(s) == 8 && isAllDigits(s) {
		return scanned{-1, atoiR(s[:4]), atoiR(s[4:6]), atoiR(s[6:]), 0}, nil
	}
	if !withDay && len(s) == 6 && isAllDigits(s) {
		return scanned{-1, atoiR(s[:4]), atoiR(s[4:]), -1, 0}, nil
	}
	era, k := readEraPrefix(s)
	i := k
	gan := false
	var ykind byte
	var yv, ymod int
	if era >= 0 {
		if i < len(s) && s[i] == '元' {
			gan = true
			yv, ymod, ykind = 1, 1, 'g'
			i++
		} else {
			t, err := readNum(s, i)
			if err != nil {
				return scanned{}, err
			}
			if t == nil {
				return scanned{}, parseErr()
			}
			if t.kind == 'a' && t.form.n > 3 {
				return scanned{}, parseErr()
			}
			ykind, yv, ymod, i = t.kind, t.val, t.mod400, t.next
		}
	} else {
		t, err := readNum(s, i)
		if err != nil {
			return scanned{}, err
		}
		if t == nil || !gregYearOK(t) {
			return scanned{}, parseErr()
		}
		ykind, yv, ymod, i = t.kind, t.val, t.mod400, t.next
	}
	if i >= len(s) {
		return scanned{}, parseErr()
	}
	sep := s[i]
	var marker bool
	if sep == '年' {
		marker = true
	} else if (sep == '.' || sep == '/' || sep == '-') && !gan && ykind == 'a' {
		marker = false
	} else {
		return scanned{}, parseErr()
	}
	i++
	t, err := readNum(s, i)
	if err != nil {
		return scanned{}, err
	}
	if t == nil || (t.kind == 'a' && t.form.n > 2) || (!marker && t.kind != 'a') {
		return scanned{}, parseErr()
	}
	mv, i := t.val, t.next
	dv := -1
	if marker {
		if i >= len(s) || s[i] != '月' {
			return scanned{}, parseErr()
		}
		i++
		if withDay {
			t, err = readNum(s, i)
			if err != nil {
				return scanned{}, err
			}
			if t == nil || (t.kind == 'a' && t.form.n > 2) {
				return scanned{}, parseErr()
			}
			dv, i = t.val, t.next
			if i >= len(s) || s[i] != '日' {
				return scanned{}, parseErr()
			}
			i++
		}
	} else if withDay {
		if i >= len(s) || s[i] != sep {
			return scanned{}, parseErr()
		}
		t, err = readNum(s, i+1)
		if err != nil {
			return scanned{}, err
		}
		if t == nil || t.kind != 'a' || t.form.n > 2 {
			return scanned{}, parseErr()
		}
		dv, i = t.val, t.next
	}
	if i != len(s) {
		return scanned{}, parseErr()
	}
	return scanned{era, yv, mv, dv, ymod}, nil
}

func eraStartYear(era int) int {
	y, _, _ := cal.FromOrd(cal.Eras[era].Start)
	return y
}

func resolveDate(sc scanned) (int, error) {
	yv, m, d := sc.year, sc.month, sc.day
	if sc.era < 0 {
		if m < 1 || m > 12 || d < 1 || d > cal.Dim(yv, m) {
			return 0, cal.InvalidErr("不正な値です", comcodes.CodeNoSuchDate)
		}
		if yv < 1 || yv > 9999 {
			return 0, cal.RangeErr("日付が範囲外です", dates.CodeYearOutOfRange)
		}
		return cal.ToOrd(yv, m, d), nil
	}
	e := cal.Eras[sc.era]
	if yv < 1 {
		return 0, cal.InvalidErr("不正な値です", dates.CodeBadEraYear)
	}
	gy := eraStartYear(sc.era) + yv - 1
	if yv > bigYr { // 年は丸めた値なので、うるう年の判定は 400 で割った余りで行う
		gy = 400 + (eraStartYear(sc.era)+sc.yearMod-1)%400
	}
	if m < 1 || m > 12 || d < 1 || d > cal.Dim(gy, m) {
		return 0, cal.InvalidErr("不正な値です", comcodes.CodeNoSuchDate)
	}
	if yv > bigYr { // はるか先の年: 通日を計算するまでもなく、元号の末日より後（または和暦の範囲より後）
		if e.HasEnd {
			return 0, cal.InvalidErr("不正な値です", dates.CodeOutsideEra)
		}
		return 0, cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	n := cal.ToOrd(gy, m, d)
	if n < cal.WarekiMinOrd {
		return 0, cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	if n < e.Start || (e.HasEnd && n > e.End) {
		return 0, cal.InvalidErr("不正な値です", dates.CodeOutsideEra)
	}
	if n > cal.WarekiMaxOrd {
		return 0, cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	return n, nil
}

func parseDateOrd(text string) (int, error) {
	s := stripWS(norm(text))
	s, wd := stripWeekday(s)
	if len(s) == 0 {
		return 0, parseErr()
	}
	s, err := squeezeWS(s)
	if err != nil {
		return 0, err
	}
	sc, err := scan(s, true)
	if err != nil {
		return 0, err
	}
	n, err := resolveDate(sc)
	if err != nil {
		return 0, err
	}
	if wd != 0 && cal.IsoWd(n) != wd {
		return 0, cal.InvalidErr("不正な値です", CodeWeekdayMismatch) // 曜日が日付と合わない
	}
	return n, nil
}

func fmtEraYear(ey int) string {
	if ey == 1 {
		return "元"
	}
	return fmt.Sprint(ey)
}

// 書式の記号（長い順）。
var tokens = []string{"yyyy", "dddd", "aaaa", "ddd", "ggg", "aaa", "yy", "mm", "dd", "gg", "ee", "m", "d", "g", "e", "E"}

func formatDateOrd(n int, pattern string) (string, error) {
	y, m, d := cal.FromOrd(n)
	wd := cal.IsoWd(n) - 1
	p := []rune(pattern)
	var out strings.Builder
	i := 0
	for i < len(p) {
		c := p[i]
		if c == '"' {
			j := -1
			for k := i + 1; k < len(p); k++ {
				if p[k] == '"' {
					j = k
					break
				}
			}
			if j < 0 {
				return "", cal.InvalidErr("不正な値です", CodeUnclosedQuote) // 決め: 閉じていない引用符は INVALID
			}
			out.WriteString(string(p[i+1 : j]))
			i = j + 1
			continue
		}
		tok := ""
		for _, t := range tokens {
			if hasPrefixAt(p, i, t) {
				tok = t
				break
			}
		}
		if tok == "" {
			out.WriteRune(c)
			i++
			continue
		}
		i += len(tok)
		switch tok {
		case "yyyy":
			fmt.Fprintf(&out, "%04d", y)
		case "yy":
			fmt.Fprintf(&out, "%02d", y%100)
		case "m":
			fmt.Fprint(&out, m)
		case "mm":
			fmt.Fprintf(&out, "%02d", m)
		case "d":
			fmt.Fprint(&out, d)
		case "dd":
			fmt.Fprintf(&out, "%02d", d)
		case "dddd":
			out.WriteString(cal.WdEn[wd])
		case "ddd":
			out.WriteString(cal.WdEn3[wd])
		case "aaaa":
			out.WriteString(cal.WdKanjiAt(wd) + "曜日")
		case "aaa":
			out.WriteString(cal.WdKanjiAt(wd))
		default:
			ei, ey, err := cal.EraParts(n)
			if err != nil {
				return "", err
			}
			e := cal.Eras[ei]
			switch tok {
			case "ggg":
				out.WriteString(e.Name)
			case "gg":
				out.WriteString(e.Short)
			case "g":
				out.WriteString(e.Abbr)
			case "e":
				fmt.Fprint(&out, ey)
			case "ee":
				fmt.Fprintf(&out, "%02d", ey)
			default:
				out.WriteString(fmtEraYear(ey))
			}
		}
	}
	return out.String(), nil
}

func formatRangeOrd(a, b, style int) (string, error) {
	if style < 0 || style > 3 {
		return "", cal.InvalidErr("不正な値です", comcodes.CodeBadEnum)
	}
	if a > b {
		return "", cal.InvalidErr("不正な値です", cal.CodeEndBeforeStart)
	}
	if style == 0 || style == 1 {
		ay, am, ad := cal.FromOrd(a)
		by, bm, bd := cal.FromOrd(b)
		left := fmt.Sprintf("%d年%d月%d日", ay, am, ad)
		if style == 1 && a == b {
			return left, nil
		}
		var right string
		switch {
		case style == 0 || ay != by:
			right = fmt.Sprintf("%d年%d月%d日", by, bm, bd)
		case am != bm:
			right = fmt.Sprintf("%d月%d日", bm, bd)
		default:
			right = fmt.Sprintf("%d日", bd)
		}
		return left + "〜" + right, nil
	}
	ea, eya, err := cal.EraParts(a)
	if err != nil {
		return "", err
	}
	eb, eyb, err := cal.EraParts(b)
	if err != nil {
		return "", err
	}
	_, am, ad := cal.FromOrd(a)
	_, bm, bd := cal.FromOrd(b)
	left := fmt.Sprintf("%s%s年%d月%d日", cal.Eras[ea].Name, fmtEraYear(eya), am, ad)
	if style == 3 && a == b {
		return left, nil
	}
	var right string
	switch {
	case style == 2 || ea != eb || eya != eyb:
		right = fmt.Sprintf("%s%s年%d月%d日", cal.Eras[eb].Name, fmtEraYear(eyb), bm, bd)
	case am != bm:
		right = fmt.Sprintf("%d月%d日", bm, bd)
	default:
		right = fmt.Sprintf("%d日", bd)
	}
	return left + "〜" + right, nil
}

func parseYearMonth(text string) (string, error) {
	s := stripWS(norm(text))
	s, err := squeezeWS(s)
	if err != nil {
		return "", err
	}
	if n := len(s); n > 1 && (s[n-1] == '分' || s[n-1] == '度') { // 決め: `分` `度` はどの書き方の後ろにもつけてよい
		s = s[:n-1]
	}
	if len(s) == 0 {
		return "", parseErr()
	}
	sc, err := scan(s, false)
	if err != nil {
		return "", err
	}
	yv, m := sc.year, sc.month
	if m < 1 || m > 12 {
		return "", cal.InvalidErr("不正な値です", cal.CodeBadMonth)
	}
	if sc.era < 0 {
		if yv < 1 || yv > 9999 {
			return "", cal.RangeErr("日付が範囲外です", dates.CodeYearOutOfRange)
		}
		return cal.FmtYM(yv, m), nil
	}
	if yv < 1 {
		return "", cal.InvalidErr("不正な値です", dates.CodeBadEraYear)
	}
	e := cal.Eras[sc.era]
	if yv > bigYr {
		if e.HasEnd {
			return "", cal.InvalidErr("不正な値です", dates.CodeOutsideEra)
		}
		return "", cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	gy := eraStartYear(sc.era) + yv - 1
	first, last := cal.ToOrd(gy, m, 1), cal.ToOrd(gy, m, cal.Dim(gy, m))
	if last < cal.WarekiMinOrd {
		return "", cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	if last < e.Start || (e.HasEnd && first > e.End) {
		return "", cal.InvalidErr("不正な値です", dates.CodeOutsideEra) // 平成 31 年 5 月・令和元年 4 月など、その元号の日が 1 日も無い月
	}
	if first > cal.WarekiMaxOrd {
		return "", cal.RangeErr("日付が範囲外です", dates.CodeWarekiOutOfRange)
	}
	return cal.FmtYM(gy, m), nil
}

func formatYearMonth(ym string, style int) (string, error) {
	y, m, err := cal.ParseYM(ym)
	if err != nil {
		return "", err
	}
	if style == 0 {
		return fmt.Sprintf("%d年%d月", y, m), nil
	}
	if style < 1 || style > 3 {
		return "", cal.InvalidErr("不正な値です", comcodes.CodeBadEnum)
	}
	last := cal.ToOrd(y, m, cal.Dim(y, m)) // 決め: 元号をまたぐ月（1989-01 など）は月末の日の元号で書く
	ei, ey, err := cal.EraParts(last)
	if err != nil {
		return "", err
	}
	e := cal.Eras[ei]
	switch style {
	case 1:
		return fmt.Sprintf("%s%s年%d月", e.Name, fmtEraYear(ey), m), nil
	case 2:
		return fmt.Sprintf("%s%d.%d", e.Abbr, ey, m), nil
	}
	return fmt.Sprintf("%s%02d.%02d", e.Abbr, ey, m), nil
}

// ParseDate は西暦・和暦・漢数字・曜日つきの日付を読んで time.Time（UTC の 0 時）にする。
func ParseDate(text string) (time.Time, error) {
	r0, err := parseDateRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookTextParseDate, text)
	}
	return r0, err
}

// parseDateRaw は ParseDate の本体（エラーの文に「見る引数」を付ける前）。
func parseDateRaw(text string) (time.Time, error) {
	n, err := parseDateOrd(text)
	if err != nil {
		return time.Time{}, err
	}
	return cal.DateOf(n)
}

// FormatDate は Excel の表示形式の日付の記号（yyyy yy m mm d dd ggg gg g e ee E aaaa aaa dddd ddd "…"）で書く。
func FormatDate(date time.Time, pattern string) (string, error) {
	r0, err := formatDateRaw(date, pattern)
	if err != nil {
		err = comcodes.Look(err, lookTextFormatDate, date, pattern)
	}
	return r0, err
}

// formatDateRaw は FormatDate の本体（エラーの文に「見る引数」を付ける前）。
func formatDateRaw(date time.Time, pattern string) (string, error) {
	n, err := toOrd(date)
	if err != nil {
		return "", err
	}
	return formatDateOrd(n, pattern)
}

// FormatRange は期間を文字にする。from が後なら INVALID。style は Range〜 の定数。
func FormatRange(from, to time.Time, style int) (string, error) {
	r0, err := formatRangeRaw(from, to, style)
	if err != nil {
		err = comcodes.Look(err, lookTextFormatRange, from, to, style)
	}
	return r0, err
}

// formatRangeRaw は FormatRange の本体（エラーの文に「見る引数」を付ける前）。
func formatRangeRaw(from, to time.Time, style int) (string, error) {
	a, err := toOrd(from)
	if err != nil {
		return "", err
	}
	b, err := toOrd(to)
	if err != nil {
		return "", err
	}
	return formatRangeOrd(a, b, style)
}

// ParseYearMonth は年月を読んで YYYY-MM にする。
func ParseYearMonth(text string) (string, error) {
	r0, err := parseYearMonthRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookTextParseYearMonth, text)
	}
	return r0, err
}

// parseYearMonthRaw は ParseYearMonth の本体（エラーの文に「見る引数」を付ける前）。
func parseYearMonthRaw(text string) (string, error) { return parseYearMonth(text) }

// FormatYearMonth は YYYY-MM を文字にする（元号をまたぐ月は月末の日の元号）。style は YM〜 の定数。
func FormatYearMonth(ym string, style int) (string, error) {
	r0, err := formatYearMonthRaw(ym, style)
	if err != nil {
		err = comcodes.Look(err, lookTextFormatYearMonth, ym, style)
	}
	return r0, err
}

// formatYearMonthRaw は FormatYearMonth の本体（エラーの文に「見る引数」を付ける前）。
func formatYearMonthRaw(ym string, style int) (string, error) { return formatYearMonth(ym, style) }

func toOrd(t time.Time) (int, error) {
	if y := t.Year(); y < 1 || y > 9999 {
		return 0, cal.RangeErr("日付が範囲外です", dates.CodeDateOutOfRange)
	}
	return cal.OrdOf(t), nil
}
