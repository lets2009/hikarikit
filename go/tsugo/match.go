package tsugo

import (
	"fmt"
	"regexp"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
	"mileage-techno.com/hikarikit/nayose"
)

// 結果の状態。
const (
	Match = "MATCH"
	Diff  = "DIFF"
	Left  = "LEFT"
	Right = "RIGHT"
	Bad   = "BAD"
)

var statuses = []string{Match, Diff, Left, Right, Bad}

// Row は結果の 1 行。Left・Right は件番号（1 始まり。無い側は 0）、Columns は違った項目の番号（, でつなぐ）。
type Row struct {
	Status  string
	Left    int
	Right   int
	Columns string
}

// List は 状態・左の件番号・右の件番号・違った列 の 4 つ組。
func (r Row) List() []string {
	return []string{r.Status, strconv.Itoa(r.Left), strconv.Itoa(r.Right), r.Columns}
}

var (
	reCols = regexp.MustCompile(`^([1-9][0-9]{0,8}):([1-9][0-9]{0,8})$`)
	reTol  = regexp.MustCompile(`^(0|[1-9][0-9]{0,17})$`)
	reNorm = regexp.MustCompile(`^(0|[1-9][0-9]{0,2})$`)
	reInt  = regexp.MustCompile(`^-?[0-9]{1,18}$`)
	reDate = regexp.MustCompile(`^([0-9]{4})-([0-9]{2})-([0-9]{2})$`)
)

type cmpSpec struct {
	left, right int
	kind        string
	tol         int64
}

type spec struct {
	keys [][2]int
	cmps []cmpSpec
	norm int
	best bool
}

func parseSpec(s string) (*spec, error) {
	seen := map[string]string{}
	for _, part := range strings.Split(s, ";") {
		i := strings.IndexByte(part, '=')
		if i < 0 {
			return nil, invalid("spec は 名前=値 を ; でつなぐ", CodeSpecSyntax)
		}
		name := part[:i]
		if _, dup := seen[name]; dup || !(name == "key" || name == "cmp" || name == "norm" || name == "match") {
			return nil, invalid("spec の名前が不正です: "+name, CodeBadSpecName)
		}
		seen[name] = part[i+1:]
	}
	keyText, ok := seen["key"]
	if !ok {
		return nil, invalid("spec に key がありません", CodeMissingKey)
	}
	sp := &spec{}
	for _, x := range strings.Split(keyText, ",") {
		m := reCols.FindStringSubmatch(x)
		if m == nil {
			return nil, invalid("key の列の組が不正です", CodeBadKey)
		}
		a, _ := strconv.Atoi(m[1])
		b, _ := strconv.Atoi(m[2])
		sp.keys = append(sp.keys, [2]int{a, b})
	}
	if cmpText, ok := seen["cmp"]; ok {
		for _, x := range strings.Split(cmpText, ",") {
			f := strings.Split(x, ":")
			if len(f) != 4 || !(f[2] == "text" || f[2] == "amount" || f[2] == "date" || f[2] == "number") || !reTol.MatchString(f[3]) {
				return nil, invalid("cmp の項目が不正です", CodeBadCmp)
			}
			m := reCols.FindStringSubmatch(f[0] + ":" + f[1])
			if m == nil {
				return nil, invalid("cmp の列の組が不正です", CodeBadCmp)
			}
			tol, _ := strconv.ParseInt(f[3], 10, 64)
			if (f[2] == "text" || f[2] == "number") && tol != 0 {
				return nil, invalid("text・number の許容は 0", CodeBadCmp)
			}
			a, _ := strconv.Atoi(m[1])
			b, _ := strconv.Atoi(m[2])
			sp.cmps = append(sp.cmps, cmpSpec{a, b, f[2], tol})
		}
	}
	if v, ok := seen["norm"]; ok {
		n, _ := strconv.Atoi(v)
		if !reNorm.MatchString(v) || n > 255 {
			return nil, invalid("norm は 0〜255", CodeBadNorm)
		}
		sp.norm = n
	}
	match := "order"
	if v, ok := seen["match"]; ok {
		match = v
	}
	if match != "order" && match != "best" {
		return nil, invalid("match は order か best", CodeBadMatchMode)
	}
	sp.best = match == "best"
	return sp, nil
}

func readInt(s string) (int64, bool) {
	if !reInt.MatchString(s) {
		return 0, false
	}
	v, err := strconv.ParseInt(s, 10, 64)
	return v, err == nil
}

// daysFromCivil は暦の日付 → 通し日数（グレゴリオ暦）。
func daysFromCivil(y, m, d int64) int64 {
	if m <= 2 {
		y--
	}
	era := y / 400 // y >= 0
	yoe := y - era*400
	mp := m + 9
	if m > 2 {
		mp = m - 3
	}
	doy := (153*mp+2)/5 + d - 1
	doe := yoe*365 + yoe/4 - yoe/100 + doy
	return era*146097 + doe - 719468
}

func readDate(s string) (int64, bool) {
	m := reDate.FindStringSubmatch(s)
	if m == nil {
		return 0, false
	}
	y, _ := strconv.ParseInt(m[1], 10, 64)
	mo, _ := strconv.ParseInt(m[2], 10, 64)
	d, _ := strconv.ParseInt(m[3], 10, 64)
	if y < 1 || mo < 1 || mo > 12 {
		return 0, false
	}
	leap := (y%4 == 0 && y%100 != 0) || y%400 == 0
	dim := []int64{31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
	if leap {
		dim[1] = 29
	}
	if d < 1 || d > dim[mo-1] {
		return 0, false
	}
	return daysFromCivil(y, mo, d), true
}

func cell(row []string, c int) string {
	if c <= len(row) {
		return row[c-1]
	}
	return ""
}

func nz(s string, norm int) string {
	if norm == 0 {
		return s
	}
	// norm は spec の解釈で 0〜255 に確かめ済みなので、NormalizeText は誤りを返さない。
	v, _ := nayose.NormalizeText(s, norm)
	return v
}

// keyOf はキー。空があれば ok=false。
func keyOf(row []string, sp *spec, side int) (string, bool) {
	var sb strings.Builder
	for _, k := range sp.keys {
		c := nz(cell(row, k[side]), sp.norm)
		if c == "" {
			return "", false
		}
		fmt.Fprintf(&sb, "%d:%s,", len(c), c)
	}
	return sb.String(), true
}

type eval struct {
	status      string
	cols        []int
	cost        int
	left, right int
}

func evaluate(lrow, rrow []string, sp *spec, li, ri int) eval {
	var bad, diff []int
	for n, c := range sp.cmps {
		n++
		a := cell(lrow, c.left)
		b := cell(rrow, c.right)
		if c.kind == "text" {
			if nz(a, sp.norm) != nz(b, sp.norm) {
				diff = append(diff, n)
			}
			continue
		}
		var x, y int64
		var ok1, ok2 bool
		if c.kind == "date" {
			x, ok1 = readDate(a)
			y, ok2 = readDate(b)
		} else {
			x, ok1 = readInt(a)
			y, ok2 = readInt(b)
		}
		if !ok1 || !ok2 {
			bad = append(bad, n)
			continue
		}
		d := x - y
		if d < 0 {
			d = -d
		}
		if d > c.tol {
			diff = append(diff, n)
		}
	}
	switch {
	case len(bad) > 0:
		return eval{Bad, bad, len(bad) + len(diff), li, ri}
	case len(diff) > 0:
		return eval{Diff, diff, len(diff), li, ri}
	}
	return eval{Match, nil, 0, li, ri}
}

func joinInts(a []int) string {
	s := make([]string, len(a))
	for i, x := range a {
		s[i] = strconv.Itoa(x)
	}
	return strings.Join(s, ",")
}

// Reconcile は left・right（文字列の表）を spec に従って突き合わせる。
// spec が不正、列の番号が表の幅を超えるときは *Error（KindInvalid）。
func Reconcile(left, right [][]string, specText string) ([]Row, error) {
	r0, err := reconcileRaw(left, right, specText)
	if err != nil {
		err = comcodes.Look(err, lookMatchReconcile, left, right, specText)
	}
	return r0, err
}

// reconcileRaw は Reconcile の本体（エラーの文に「見る引数」を付ける前）。
func reconcileRaw(left, right [][]string, specText string) ([]Row, error) {
	sp, err := parseSpec(specText)
	if err != nil {
		return nil, err
	}
	for side, tbl := range [][][]string{left, right} {
		if len(tbl) == 0 {
			continue
		}
		width := 0
		for _, r := range tbl {
			if len(r) > width {
				width = len(r)
			}
		}
		for _, k := range sp.keys {
			if k[side] > width {
				return nil, invalid("列の番号が表の幅を超えています", CodeColumnBeyondWidth)
			}
		}
		for _, c := range sp.cmps {
			col := c.left
			if side == 1 {
				col = c.right
			}
			if col > width {
				return nil, invalid("列の番号が表の幅を超えています", CodeColumnBeyondWidth)
			}
		}
	}
	lok := make([]bool, len(left))
	rok := make([]bool, len(right))
	lby := map[string][]int{}
	rby := map[string][]int{}
	for i, row := range left {
		k, ok := keyOf(row, sp, 0)
		lok[i] = ok
		if ok {
			lby[k] = append(lby[k], i+1)
		}
	}
	for j, row := range right {
		k, ok := keyOf(row, sp, 1)
		rok[j] = ok
		if ok {
			rby[k] = append(rby[k], j+1)
		}
	}
	pairs := map[int]eval{}
	usedRight := map[int]bool{}
	for key, ls := range lby {
		rs, ok := rby[key]
		if !ok {
			continue
		}
		var chosen []eval
		if !sp.best {
			m := len(ls)
			if len(rs) < m {
				m = len(rs)
			}
			for t := 0; t < m; t++ {
				ev := evaluate(left[ls[t]-1], right[rs[t]-1], sp, ls[t], rs[t])
				chosen = append(chosen, ev)
			}
		} else {
			var all []eval
			for _, l := range ls {
				for _, r := range rs {
					ev := evaluate(left[l-1], right[r-1], sp, l, r)
					all = append(all, ev)
				}
			}
			sort.SliceStable(all, func(a, b int) bool {
				x, y := all[a], all[b]
				if x.cost != y.cost {
					return x.cost < y.cost
				}
				if x.left != y.left {
					return x.left < y.left
				}
				return x.right < y.right
			})
			ul, ur := map[int]bool{}, map[int]bool{}
			for _, ev := range all {
				if !ul[ev.left] && !ur[ev.right] {
					ul[ev.left], ur[ev.right] = true, true
					chosen = append(chosen, ev)
				}
			}
		}
		for _, ev := range chosen {
			pairs[ev.left] = ev
			usedRight[ev.right] = true
		}
	}
	out := []Row{}
	for i := 1; i <= len(left); i++ {
		if !lok[i-1] {
			out = append(out, Row{Bad, i, 0, ""})
		} else if ev, ok := pairs[i]; ok {
			out = append(out, Row{ev.status, i, ev.right, joinInts(ev.cols)})
		} else {
			out = append(out, Row{Left, i, 0, ""})
		}
	}
	for j := 1; j <= len(right); j++ {
		if !rok[j-1] {
			out = append(out, Row{Bad, 0, j, ""})
		} else if !usedRight[j] {
			out = append(out, Row{Right, 0, j, ""})
		}
	}
	return out, nil
}

// Summary は結果を数えて「MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数」にする。
// 知らない状態があるときは *Error（KindInvalid）。引数は結果の 1 列目（状態）の並び。
func Summary(statusList []string) (string, error) {
	r0, err := summaryRaw(statusList)
	if err != nil {
		err = comcodes.Look(err, lookMatchSummary, statusList)
	}
	return r0, err
}

// summaryRaw は Summary の本体（エラーの文に「見る引数」を付ける前）。
func summaryRaw(statusList []string) (string, error) {
	counts := make([]int, len(statuses))
	for _, st := range statusList {
		found := false
		for i, s := range statuses {
			if s == st {
				counts[i]++
				found = true
				break
			}
		}
		if !found {
			return "", invalid("状態が不正です: "+st, CodeBadStatus)
		}
	}
	parts := make([]string, len(statuses))
	for i, s := range statuses {
		parts[i] = s + " " + strconv.Itoa(counts[i])
	}
	return strings.Join(parts, "|"), nil
}
