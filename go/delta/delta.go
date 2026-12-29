package delta

import (
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
)

type spec struct {
	key            []int
	cols           []int
	hasCols        bool
	header, dupkey int
	trim           int
	num            []int
}

func deltaSpec(text string) spec {
	o := m.ParseOpts(text, []string{"key", "cols", "header", "dupkey", "trim", "num"}, "key")
	var s spec
	s.key = m.ParseCols(o["key"], "key", 20)
	s.cols, s.hasCols = m.OptCols(o, "cols", m.MaxCols)
	if s.hasCols {
		for _, c := range s.cols {
			for _, k := range s.key {
				if c == k {
					panic(bz.InvalidW("cols", "", CodeColsOverlapKey))
				}
			}
		}
	}
	s.num, _ = m.OptCols(o, "num", m.MaxCols)
	s.header = m.OptInt(o, "header", 0, 1, 0)
	s.dupkey = m.OptInt(o, "dupkey", 0, 2, 0)
	s.trim = m.OptInt(o, "trim", 0, 1, 0)
	return s
}

type keyed struct {
	k   []string
	row []string
}

func cmpKey(a, b []string) int {
	for i := 0; i < len(a) && i < len(b); i++ {
		if a[i] != b[i] {
			if a[i] < b[i] {
				return -1
			}
			return 1
		}
	}
	return len(a) - len(b)
}

func equalKey(a, b []string) bool { return cmpKey(a, b) == 0 }

// loadKeyed はキーの順に並べた [(キーの組, 行)]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定。
func loadKeyed(table [][]string, s spec, label string) []keyed {
	m.CheckTable(table)
	type item struct {
		k   []string
		i   int
		row []string
	}
	items := make([]item, 0, len(table))
	for idx, r := range table {
		i := idx + 1
		if s.header == 1 && i == 1 {
			continue
		}
		k := make([]string, len(s.key))
		for j, c := range s.key {
			v := m.Cell(r, c)
			if s.trim == 1 {
				v = m.Strip(v)
			}
			k[j] = v
		}
		items = append(items, item{k, i, r})
	}
	sort.SliceStable(items, func(a, b int) bool { return cmpKey(items[a].k, items[b].k) < 0 })
	out := []keyed{}
	var dups []int
	for _, it := range items {
		if len(out) > 0 && equalKey(out[len(out)-1].k, it.k) {
			dups = append(dups, it.i)
			if s.dupkey == 2 {
				out[len(out)-1] = keyed{it.k, it.row}
			}
			continue
		}
		out = append(out, keyed{it.k, it.row})
	}
	if len(dups) > 0 && s.dupkey == 0 {
		mn := dups[0]
		for _, d := range dups {
			if d < mn {
				mn = d
			}
		}
		panic(bz.InvalidW(label+":"+strconv.Itoa(mn), "", CodeDuplicateKey)) // 2 回目以降の行のうち、いちばん若い行
	}
	return out
}

func cellsEqual(a, b string, trim, numeric bool) bool {
	if trim {
		a, b = m.Strip(a), m.Strip(b)
	}
	if numeric {
		if a == "" && b == "" {
			return true
		}
		same := false
		if e := m.Try(func() { same = m.DecCmp(m.ReadNumber(a, 0), m.ReadNumber(b, 0)) == 0 }); e != nil {
			return a == b
		}
		return same
	}
	return a == b
}

type event struct {
	kind   byte // 'D' 'A' 'C' 'U'
	ra, rb []string
	hasA   bool
	hasB   bool
	ch     []int
}

func in(xs []int, c int) bool {
	for _, x := range xs {
		if x == c {
			return true
		}
	}
	return false
}

func compute(before, after [][]string, specText string) ([]event, []int) {
	s := deltaSpec(specText)
	A := loadKeyed(before, s, "before")
	B := loadKeyed(after, s, "after")
	w := m.Width(before)
	if wa := m.Width(after); wa > w {
		w = wa
	}
	cmpCols := s.cols
	if !s.hasCols {
		cmpCols = nil
		for c := 1; c <= w; c++ {
			if !in(s.key, c) {
				cmpCols = append(cmpCols, c)
			}
		}
	}
	var events []event
	i, j := 0, 0
	for i < len(A) || j < len(B) {
		switch {
		case j >= len(B) || (i < len(A) && cmpKey(A[i].k, B[j].k) < 0):
			events = append(events, event{kind: 'D', ra: A[i].row, hasA: true})
			i++
		case i >= len(A) || cmpKey(B[j].k, A[i].k) < 0:
			events = append(events, event{kind: 'A', rb: B[j].row, hasB: true})
			j++
		default:
			ra, rb := A[i].row, B[j].row
			var ch []int
			for _, c := range cmpCols {
				if !cellsEqual(m.Cell(ra, c), m.Cell(rb, c), s.trim == 1, in(s.num, c)) {
					ch = append(ch, c)
				}
			}
			kind := byte('U')
			if len(ch) > 0 {
				kind = 'C'
			}
			events = append(events, event{kind: kind, ra: ra, rb: rb, hasA: true, hasB: true, ch: ch})
			i++
			j++
		}
	}
	return events, s.key
}

func copyRow(r []string) []string { return append([]string{}, r...) }

// DiffDiff は前後の表の差分（追加・変更の列・削除）。
func DiffDiff(before, after [][]string, specText string) (r [][]string, err error) {
	r, err = diffDiffRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffDiff, before, after, specText)
	}
	return
}

// diffDiffRaw は DiffDiff の本体（エラーの文に「見る引数」を付ける前）。
func diffDiffRaw(before, after [][]string, specText string) (r [][]string, err error) {
	defer bz.Catch(&err)
	events, key := compute(before, after, specText)
	out := [][]string{}
	for _, e := range events {
		src := e.ra
		if e.hasB {
			src = e.rb
		}
		keycells := make([]string, len(key))
		for i, c := range key {
			keycells[i] = m.Cell(src, c)
		}
		switch e.kind {
		case 'A', 'D':
			out = append(out, append([]string{string(e.kind), "0", "", ""}, keycells...))
		case 'C':
			for _, c := range e.ch {
				out = append(out, append([]string{"C", strconv.Itoa(c), m.Cell(e.ra, c), m.Cell(e.rb, c)}, keycells...))
			}
		}
	}
	return out, nil
}

func rowsOf(before, after [][]string, specText string, kind byte, useAfter bool) [][]string {
	events, _ := compute(before, after, specText)
	out := [][]string{}
	for _, e := range events {
		if e.kind == kind {
			if useAfter {
				out = append(out, copyRow(e.rb))
			} else {
				out = append(out, copyRow(e.ra))
			}
		}
	}
	return out
}

// DiffAdded は追加された行。
func DiffAdded(before, after [][]string, specText string) (r [][]string, err error) {
	r, err = diffAddedRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffAdded, before, after, specText)
	}
	return
}

// diffAddedRaw は DiffAdded の本体（エラーの文に「見る引数」を付ける前）。
func diffAddedRaw(before, after [][]string, specText string) (r [][]string, err error) {
	defer bz.Catch(&err)
	return rowsOf(before, after, specText, 'A', true), nil
}

// DiffDeleted は削除された行。
func DiffDeleted(before, after [][]string, specText string) (r [][]string, err error) {
	r, err = diffDeletedRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffDeleted, before, after, specText)
	}
	return
}

// diffDeletedRaw は DiffDeleted の本体（エラーの文に「見る引数」を付ける前）。
func diffDeletedRaw(before, after [][]string, specText string) (r [][]string, err error) {
	defer bz.Catch(&err)
	return rowsOf(before, after, specText, 'D', false), nil
}

// DiffChangedRows は変更された行（後の姿）。
func DiffChangedRows(before, after [][]string, specText string) (r [][]string, err error) {
	r, err = diffChangedRowsRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffChangedRows, before, after, specText)
	}
	return
}

// diffChangedRowsRaw は DiffChangedRows の本体（エラーの文に「見る引数」を付ける前）。
func diffChangedRowsRaw(before, after [][]string, specText string) (r [][]string, err error) {
	defer bz.Catch(&err)
	return rowsOf(before, after, specText, 'C', true), nil
}

// DiffSummary は追加・変更・削除・変更なしの件数。
func DiffSummary(before, after [][]string, specText string) (r []int, err error) {
	r, err = diffSummaryRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffSummary, before, after, specText)
	}
	return
}

// diffSummaryRaw は DiffSummary の本体（エラーの文に「見る引数」を付ける前）。
func diffSummaryRaw(before, after [][]string, specText string) (r []int, err error) {
	defer bz.Catch(&err)
	events, _ := compute(before, after, specText)
	var a, c, d, u int
	for _, e := range events {
		switch e.kind {
		case 'A':
			a++
		case 'C':
			c++
		case 'D':
			d++
		default:
			u++
		}
	}
	return []int{a, c, d, u}, nil
}

// DiffChangedColumns は列ごとの変更の件数。
func DiffChangedColumns(before, after [][]string, specText string) (r [][]string, err error) {
	r, err = diffChangedColumnsRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffChangedColumns, before, after, specText)
	}
	return
}

// diffChangedColumnsRaw は DiffChangedColumns の本体（エラーの文に「見る引数」を付ける前）。
func diffChangedColumnsRaw(before, after [][]string, specText string) (r [][]string, err error) {
	defer bz.Catch(&err)
	events, _ := compute(before, after, specText)
	cnt := map[int]int{}
	for _, e := range events {
		for _, c := range e.ch {
			cnt[c]++
		}
	}
	cols := make([]int, 0, len(cnt))
	for c := range cnt {
		cols = append(cols, c)
	}
	sort.Ints(cols)
	out := [][]string{}
	for _, c := range cols {
		out = append(out, []string{strconv.Itoa(c), strconv.Itoa(cnt[c])})
	}
	return out, nil
}

// DiffIsSame は前後で差分が無いか。
func DiffIsSame(before, after [][]string, specText string) (r bool, err error) {
	r, err = diffIsSameRaw(before, after, specText)
	if err != nil {
		err = comcodes.Look(err, lookDiffIsSame, before, after, specText)
	}
	return
}

// diffIsSameRaw は DiffIsSame の本体（エラーの文に「見る引数」を付ける前）。
func diffIsSameRaw(before, after [][]string, specText string) (r bool, err error) {
	defer bz.Catch(&err)
	events, _ := compute(before, after, specText)
	for _, e := range events {
		if e.kind != 'U' {
			return false, nil
		}
	}
	return true, nil
}
