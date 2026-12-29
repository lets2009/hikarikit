package reconciletotals

import (
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"math/big"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
)

type digest = [32]byte

func enc(c string) []byte { return []byte(strconv.Itoa(len(c)) + ":" + c) }

// cellDigest は列のセル 1 つのダイジェスト（32 バイト）。
func cellDigest(c string) digest { return sha256.Sum256(append([]byte("C"), enc(c)...)) }

func rowDigest(cells []string) digest {
	b := []byte("R" + strconv.Itoa(len(cells)) + ";")
	for _, c := range cells {
		b = append(b, enc(c)...)
	}
	return sha256.Sum256(b)
}

var mod128 = new(big.Int).Lsh(big.NewInt(1), 128)

// setHash は順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする。
func setHash(ds []digest) string {
	t := new(big.Int)
	for _, d := range ds {
		t.Add(t, new(big.Int).SetBytes(d[:16]))
		t.Mod(t, mod128)
	}
	return fmt.Sprintf("%032x", t)
}

// orderedHash は順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする。
func orderedHash(ds []digest) string {
	h := sha256.New()
	for _, d := range ds {
		h.Write(d[:])
	}
	return hex.EncodeToString(h.Sum(nil)[:16])
}

func normCell(c string, trim, num bool) string {
	if trim {
		c = m.Strip(c)
	}
	if num {
		if m.Strip(c) == "" {
			return ""
		}
		d := m.ReadNumber(c, 2)
		return m.FmtDec(d.V, d.S)
	}
	return c
}

func colNorm(rows []m.Row, col int, trim, num bool) []string {
	out := make([]string, 0, len(rows))
	for _, r := range rows {
		var v string
		if e := m.Try(func() { v = normCell(m.Cell(r.Row, col), trim, num) }); e != nil {
			panic(m.At(e, strconv.Itoa(r.N)))
		}
		out = append(out, v)
	}
	return out
}

func colOpts(options string) (header, trim, num bool) {
	o := m.ParseOpts(options, []string{"header", "trim", "num"})
	header = m.OptInt(o, "header", 0, 1, 0) == 1
	trim = m.OptInt(o, "trim", 0, 1, 0) == 1
	num = m.OptInt(o, "num", 0, 1, 0) == 1
	return
}

type rowOpt struct {
	header, trim bool
	num          []int
	cols         []int
	hasCols      bool
}

func rowOpts(options string, allowed ...string) rowOpt {
	if len(allowed) == 0 {
		allowed = []string{"header", "trim", "num", "cols"}
	}
	o := m.ParseOpts(options, allowed)
	var r rowOpt
	r.header = m.OptInt(o, "header", 0, 1, 0) == 1
	r.trim = m.OptInt(o, "trim", 0, 1, 0) == 1
	r.num, _ = m.OptCols(o, "num", m.MaxCols)
	r.cols, r.hasCols = m.OptCols(o, "cols", m.MaxCols)
	return r
}

func hasInt(xs []int, v int) bool {
	for _, x := range xs {
		if x == v {
			return true
		}
	}
	return false
}

// rowCells は選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。
func rowCells(row []string, cols []int, hasCols bool, ncolsAll int, trim bool, num []int, ri int) []string {
	cs := cols
	if !hasCols {
		cs = make([]int, ncolsAll)
		for i := range cs {
			cs[i] = i + 1
		}
	}
	out := make([]string, 0, len(cs))
	for p, c := range cs {
		var v string
		if e := m.Try(func() { v = normCell(m.Cell(row, c), trim, hasInt(num, p+1)) }); e != nil {
			panic(m.At(e, strconv.Itoa(ri)+":"+strconv.Itoa(c)))
		}
		out = append(out, v)
	}
	return out
}

func digests(table [][]string, h, t bool, num []int, cols []int, hasCols bool) []digest {
	rows := m.DataRows(table, h)
	w := m.Width(table)
	out := make([]digest, 0, len(rows))
	for _, r := range rows {
		out = append(out, rowDigest(rowCells(r.Row, cols, hasCols, w, t, num, r.N)))
	}
	return out
}

func readColNums(rows []m.Row, col, blankMode int) []m.Dec {
	var vals []m.Dec
	for _, r := range rows {
		c := m.Cell(r.Row, col)
		if m.Strip(c) == "" {
			if blankMode == 1 {
				panic(bz.InvalidW(strconv.Itoa(r.N), "", CodeBlankNumber))
			}
			continue
		}
		var v m.Dec
		if e := m.Try(func() { v = m.ReadNumber(c, 0) }); e != nil {
			panic(m.At(e, strconv.Itoa(r.N)))
		}
		vals = append(vals, v)
	}
	return vals
}

type ctItem struct {
	col  int
	kind string
}

var ctKinds = []string{"sum", "hash", "ordhash", "nonblank", "blank", "distinct"}

func parseCtSpec(text string) ([]ctItem, string) {
	o := m.ParseOpts(text, []string{"cols", "table"})
	var items []ctItem
	if v, ok := o["cols"]; ok {
		parts := strings.Split(v, ",")
		if len(parts) > m.MaxCols {
			panic(bz.InvalidW("cols", "", CodeBadControlSpec))
		}
		for _, p := range parts {
			c, k, _ := strings.Cut(p, ":")
			ok := m.IsDig(c) && len(c) <= 4 && c[0] != '0' && m.Atoi(c) <= m.MaxCols
			if ok {
				ok = false
				for _, x := range ctKinds {
					if x == k {
						ok = true
					}
				}
			}
			if !ok {
				panic(bz.InvalidW("cols", "", CodeBadControlSpec))
			}
			items = append(items, ctItem{m.Atoi(c), k})
		}
	}
	tk, has := o["table"]
	if has && tk != "hash" && tk != "ordhash" {
		panic(bz.InvalidW("table", "", CodeBadControlSpec))
	}
	return items, tk
}

func sha256Hex(b []byte) string {
	d := sha256.Sum256(b)
	return hex.EncodeToString(d[:])
}

// TotalSha256Hex は SHA-256 を 16 進で出す（UTF-8）。
func TotalSha256Hex(t string) (r string, err error) {
	defer bz.Catch(&err)
	return sha256Hex([]byte(t)), nil
}

func colDigests(vals []string) []digest {
	ds := make([]digest, len(vals))
	for i, v := range vals {
		ds[i] = cellDigest(v)
	}
	return ds
}

// TotalColumnHash は列のハッシュ（行の順によらない）。
func TotalColumnHash(table [][]string, col int, options string) (r string, err error) {
	r, err = totalColumnHashRaw(table, col, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalColumnHash, table, col, options)
	}
	return
}

// totalColumnHashRaw は TotalColumnHash の本体（エラーの文に「見る引数」を付ける前）。
func totalColumnHashRaw(table [][]string, col int, options string) (r string, err error) {
	defer bz.Catch(&err)
	m.NeedCol(col)
	h, t, n := colOpts(options)
	vals := colNorm(m.DataRows(table, h), col, t, n)
	return setHash(colDigests(vals)), nil
}

// TotalColumnHashOrdered は列のハッシュ（行の順を含む）。
func TotalColumnHashOrdered(table [][]string, col int, options string) (r string, err error) {
	r, err = totalColumnHashOrderedRaw(table, col, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalColumnHashOrdered, table, col, options)
	}
	return
}

// totalColumnHashOrderedRaw は TotalColumnHashOrdered の本体（エラーの文に「見る引数」を付ける前）。
func totalColumnHashOrderedRaw(table [][]string, col int, options string) (r string, err error) {
	defer bz.Catch(&err)
	m.NeedCol(col)
	h, t, n := colOpts(options)
	vals := colNorm(m.DataRows(table, h), col, t, n)
	return orderedHash(colDigests(vals)), nil
}

// TotalRowHash は 1 行のハッシュ。
func TotalRowHash(cells []string, options string) (r string, err error) {
	r, err = totalRowHashRaw(cells, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalRowHash, cells, options)
	}
	return
}

// totalRowHashRaw は TotalRowHash の本体（エラーの文に「見る引数」を付ける前）。
func totalRowHashRaw(cells []string, options string) (r string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(options, []string{"trim", "num"})
	t := m.OptInt(o, "trim", 0, 1, 0) == 1
	num, _ := m.OptCols(o, "num", m.MaxCols)
	if len(cells) > m.MaxCols {
		panic(bz.RangeErr("範囲の外です", CodeRowTooWide))
	}
	d := rowDigest(rowCells(cells, nil, false, len(cells), t, num, 1))
	return hex.EncodeToString(d[:])[:32], nil
}

// TotalTableHash は表のハッシュ（行の順によらない）。
func TotalTableHash(table [][]string, options string) (r string, err error) {
	r, err = totalTableHashRaw(table, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalTableHash, table, options)
	}
	return
}

// totalTableHashRaw は TotalTableHash の本体（エラーの文に「見る引数」を付ける前）。
func totalTableHashRaw(table [][]string, options string) (r string, err error) {
	defer bz.Catch(&err)
	ro := rowOpts(options)
	return setHash(digests(table, ro.header, ro.trim, ro.num, ro.cols, ro.hasCols)), nil
}

// TotalTableHashOrdered は表のハッシュ（行の順を含む）。
func TotalTableHashOrdered(table [][]string, options string) (r string, err error) {
	r, err = totalTableHashOrderedRaw(table, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalTableHashOrdered, table, options)
	}
	return
}

// totalTableHashOrderedRaw は TotalTableHashOrdered の本体（エラーの文に「見る引数」を付ける前）。
func totalTableHashOrderedRaw(table [][]string, options string) (r string, err error) {
	defer bz.Catch(&err)
	ro := rowOpts(options)
	return orderedHash(digests(table, ro.header, ro.trim, ro.num, ro.cols, ro.hasCols)), nil
}

// TotalColumnSum は列の合計（小数も正確に）。
func TotalColumnSum(table [][]string, col int, options string) (r string, err error) {
	r, err = totalColumnSumRaw(table, col, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalColumnSum, table, col, options)
	}
	return
}

// totalColumnSumRaw は TotalColumnSum の本体（エラーの文に「見る引数」を付ける前）。
func totalColumnSumRaw(table [][]string, col int, options string) (r string, err error) {
	defer bz.Catch(&err)
	m.NeedCol(col)
	o := m.ParseOpts(options, []string{"header", "blank"})
	h, b := m.OptInt(o, "header", 0, 1, 0) == 1, m.OptInt(o, "blank", 0, 1, 0)
	t, s := m.SumScaled(readColNums(m.DataRows(table, h), col, b), true)
	return m.FmtDec(t, s), nil
}

// TotalGroupTotals はキーごとの件数と合計。
func TotalGroupTotals(table [][]string, kcol, vcol int, options string) (r [][]string, err error) {
	r, err = totalGroupTotalsRaw(table, kcol, vcol, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalGroupTotals, table, kcol, vcol, options)
	}
	return
}

// totalGroupTotalsRaw は TotalGroupTotals の本体（エラーの文に「見る引数」を付ける前）。
func totalGroupTotalsRaw(table [][]string, kcol, vcol int, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	m.NeedCol(kcol)
	m.NeedCol(vcol)
	o := m.ParseOpts(options, []string{"header", "trim"})
	h, tr := m.OptInt(o, "header", 0, 1, 0) == 1, m.OptInt(o, "trim", 0, 1, 0) == 1
	rows := m.DataRows(table, h)
	type grp struct {
		n  int
		vs []m.Dec
	}
	groups := map[string]*grp{}
	var allv []m.Dec
	for _, row := range rows {
		k := m.Cell(row.Row, kcol)
		if tr {
			k = m.Strip(k)
		}
		g := groups[k]
		if g == nil {
			g = &grp{}
			groups[k] = g
		}
		g.n++
		c := m.Cell(row.Row, vcol)
		if m.Strip(c) != "" {
			var v m.Dec
			if e := m.Try(func() { v = m.ReadNumber(c, 0) }); e != nil {
				panic(m.At(e, strconv.Itoa(row.N)))
			}
			g.vs = append(g.vs, v)
			allv = append(allv, v)
		}
	}
	sc := 0
	for _, d := range allv {
		if d.S > sc {
			sc = d.S
		}
	}
	if sc > m.MaxScaleSum {
		panic(bz.RangeErr("範囲の外です", m.CodeScaleTooLarge))
	}
	keys := make([]string, 0, len(groups))
	for k := range groups {
		keys = append(keys, k)
	}
	sort.Strings(keys)
	out := [][]string{}
	for _, k := range keys {
		g := groups[k]
		tot, _ := m.SumScaled(append(append([]m.Dec{}, g.vs...), m.Dec{V: big.NewInt(0), S: sc}), true)
		out = append(out, []string{k, strconv.Itoa(g.n), m.FmtDec(tot, sc)})
	}
	return out, nil
}

// TotalControlTotals はコントロールトータル（件数・合計・ハッシュ）を出す。
func TotalControlTotals(table [][]string, spec, options string) (r [][]string, err error) {
	r, err = totalControlTotalsRaw(table, spec, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalControlTotals, table, spec, options)
	}
	return
}

// totalControlTotalsRaw は TotalControlTotals の本体（エラーの文に「見る引数」を付ける前）。
func totalControlTotalsRaw(table [][]string, spec, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	items, tk := parseCtSpec(spec)
	ro := rowOpts(options, "header", "trim", "num")
	rows := m.DataRows(table, ro.header)
	out := [][]string{{"0", "rows", strconv.Itoa(len(rows))}}
	for _, it := range items {
		col, k := it.col, it.kind
		cs := strconv.Itoa(col)
		if k == "sum" {
			ts, sc := m.SumScaled(readColNums(rows, col, 0), true)
			out = append(out, []string{cs, k, m.FmtDec(ts, sc)})
			continue
		}
		vals := colNorm(rows, col, ro.trim, hasInt(ro.num, col))
		switch k {
		case "hash":
			out = append(out, []string{cs, k, setHash(colDigests(vals))})
		case "ordhash":
			out = append(out, []string{cs, k, orderedHash(colDigests(vals))})
		case "nonblank":
			n := 0
			for _, v := range vals {
				if m.Strip(v) != "" {
					n++
				}
			}
			out = append(out, []string{cs, k, strconv.Itoa(n)})
		case "blank":
			n := 0
			for _, v := range vals {
				if m.Strip(v) == "" {
					n++
				}
			}
			out = append(out, []string{cs, k, strconv.Itoa(n)})
		default:
			set := map[string]bool{}
			for _, v := range vals {
				if m.Strip(v) != "" {
					set[v] = true
				}
			}
			out = append(out, []string{cs, k, strconv.Itoa(len(set))})
		}
	}
	if tk != "" {
		ds := digests(table, ro.header, ro.trim, ro.num, nil, false)
		if tk == "hash" {
			out = append(out, []string{"0", "table" + tk, setHash(ds)})
		} else {
			out = append(out, []string{"0", "table" + tk, orderedHash(ds)})
		}
	}
	return out, nil
}

// totKey は (列番号, 種類)。列番号は先頭の 0 を除いた 10 進の文字列（桁数が大きくても数として比べる）。
type totKey struct{ n, kind string }

func normNum(s string) string {
	s = strings.TrimLeft(s, "0")
	if s == "" {
		return "0"
	}
	return s
}

func totLess(a, b totKey) bool {
	if len(a.n) != len(b.n) {
		return len(a.n) < len(b.n)
	}
	if a.n != b.n {
		return a.n < b.n
	}
	return a.kind < b.kind
}

// TotalCompareTotals は移行の前後のコントロールトータルを突き合わせる。
func TotalCompareTotals(a, b [][]string) (r [][]string, err error) {
	r, err = totalCompareTotalsRaw(a, b)
	if err != nil {
		err = comcodes.Look(err, lookTotalCompareTotals, a, b)
	}
	return
}

// totalCompareTotalsRaw は TotalCompareTotals の本体（エラーの文に「見る引数」を付ける前）。
func totalCompareTotalsRaw(a, b [][]string) (r [][]string, err error) {
	defer bz.Catch(&err)
	all := append(append([][]string{}, a...), b...)
	for _, row := range all {
		if len(row) != 3 {
			panic(bz.ShapeErr("表の列の数が違います")) // 表の列の数が決まった形（列|種類|値）と違う
		}
	}
	for _, row := range all {
		if !m.IsDig(row[0]) {
			panic(bz.Invalid("不正な値です", CodeBadTotalColumn))
		}
	}
	da := map[totKey]string{}
	db := map[totKey]string{}
	for _, row := range a {
		da[totKey{normNum(row[0]), row[1]}] = row[2]
	}
	for _, row := range b {
		db[totKey{normNum(row[0]), row[1]}] = row[2]
	}
	keys := make([]totKey, 0, len(da)+len(db))
	for k := range da {
		keys = append(keys, k)
	}
	for k := range db {
		if _, ok := da[k]; !ok {
			keys = append(keys, k)
		}
	}
	sort.Slice(keys, func(i, j int) bool { return totLess(keys[i], keys[j]) })
	out := [][]string{}
	for _, k := range keys {
		x, inA := da[k]
		y, inB := db[k]
		switch {
		case inA && inB:
			same := x == y
			if !same && k.kind == "sum" {
				if e := m.Try(func() { same = m.DecCmp(m.ReadNumber(x, 0), m.ReadNumber(y, 0)) == 0 }); e != nil {
					same = false
				}
			}
			res := "NG"
			if same {
				res = "OK"
			}
			out = append(out, []string{k.n, k.kind, x, y, res})
		case inA:
			out = append(out, []string{k.n, k.kind, x, "", "前のみ"})
		default:
			out = append(out, []string{k.n, k.kind, "", y, "後のみ"})
		}
	}
	return out, nil
}

type rowHash struct {
	n   int
	hex string
}

// TotalUnmatchedRows は移行の前後で、相手のない行を特定する。
func TotalUnmatchedRows(before, after [][]string, options string) (r [][]string, err error) {
	r, err = totalUnmatchedRowsRaw(before, after, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalUnmatchedRows, before, after, options)
	}
	return
}

// totalUnmatchedRowsRaw は TotalUnmatchedRows の本体（エラーの文に「見る引数」を付ける前）。
func totalUnmatchedRowsRaw(before, after [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(options, []string{"header", "trim", "num", "cols", "cols_b"})
	h, t := m.OptInt(o, "header", 0, 1, 0) == 1, m.OptInt(o, "trim", 0, 1, 0) == 1
	num, _ := m.OptCols(o, "num", m.MaxCols)
	ca, hasA := m.OptCols(o, "cols", m.MaxCols)
	cb, hasB := m.OptCols(o, "cols_b", m.MaxCols)
	if !hasB {
		cb, hasB = ca, hasA
	}
	digs := func(table [][]string, cols []int, hasCols bool) []rowHash {
		w := m.Width(table)
		var out []rowHash
		for _, row := range m.DataRows(table, h) {
			d := rowDigest(rowCells(row.Row, cols, hasCols, w, t, num, row.N))
			out = append(out, rowHash{row.N, hex.EncodeToString(d[:])[:32]})
		}
		return out
	}
	da, db := digs(before, ca, hasA), digs(after, cb, hasB)
	less := func(x []rowHash) func(i, j int) bool {
		return func(i, j int) bool {
			if x[i].hex != x[j].hex {
				return x[i].hex < x[j].hex
			}
			return x[i].n < x[j].n
		}
	}
	sa := append([]rowHash{}, da...)
	sb := append([]rowHash{}, db...)
	sort.Slice(sa, less(sa))
	sort.Slice(sb, less(sb))
	i, j := 0, 0
	var ua, ub []rowHash
	for i < len(sa) && j < len(sb) {
		switch {
		case sa[i].hex == sb[j].hex:
			i++
			j++
		case sa[i].hex < sb[j].hex:
			ua = append(ua, sa[i])
			i++
		default:
			ub = append(ub, sb[j])
			j++
		}
	}
	ua = append(ua, sa[i:]...)
	ub = append(ub, sb[j:]...)
	byRow := func(x []rowHash) {
		sort.Slice(x, func(i, j int) bool { return x[i].n < x[j].n }) // 行の番号は重複しない
	}
	byRow(ua)
	byRow(ub)
	out := [][]string{}
	for _, x := range ua {
		out = append(out, []string{"前", strconv.Itoa(x.n), x.hex})
	}
	for _, x := range ub {
		out = append(out, []string{"後", strconv.Itoa(x.n), x.hex})
	}
	return out, nil
}

// TotalBlockHashes は行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。
func TotalBlockHashes(table [][]string, size int, options string) (r [][]string, err error) {
	r, err = totalBlockHashesRaw(table, size, options)
	if err != nil {
		err = comcodes.Look(err, lookTotalBlockHashes, table, size, options)
	}
	return
}

// totalBlockHashesRaw は TotalBlockHashes の本体（エラーの文に「見る引数」を付ける前）。
func totalBlockHashesRaw(table [][]string, size int, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	if size < 1 {
		panic(bz.Invalid("不正な値です", CodeBadBlockSize))
	}
	if size > m.MaxLen*10 {
		panic(bz.RangeErr("範囲の外です", CodeBlockSizeTooLarge))
	}
	ro := rowOpts(options)
	rows := m.DataRows(table, ro.header)
	w := m.Width(table)
	out := [][]string{}
	for s := 0; s < len(rows); s += size {
		e := s + size
		if e > len(rows) {
			e = len(rows)
		}
		blk := rows[s:e]
		ds := make([]digest, 0, len(blk))
		for _, row := range blk {
			ds = append(ds, rowDigest(rowCells(row.Row, ro.cols, ro.hasCols, w, ro.trim, ro.num, row.N)))
		}
		out = append(out, []string{strconv.Itoa(blk[0].N), strconv.Itoa(blk[len(blk)-1].N), orderedHash(ds)})
	}
	return out, nil
}
