package validate

import (
	"math/big"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
)

func optsCheck(options string) (header, trim, nulls, all bool, maxe int) {
	o := m.ParseOpts(options, []string{"header", "trim", "nulls", "all", "max_errors"})
	header = m.OptInt(o, "header", 0, 1, 0) == 1
	trim = m.OptInt(o, "trim", 0, 1, 0) == 1
	nulls = m.OptInt(o, "nulls", 0, 1, 0) == 1
	all = m.OptInt(o, "all", 0, 1, 0) == 1
	maxe = m.OptInt(o, "max_errors", 1, 10000000, 1000000)
	return
}

func keyCols(cols []string) []int {
	if len(cols) == 0 || len(cols) > 20 {
		panic(bz.Invalid("不正な値です", CodeBadKeyColumns))
	}
	var out []int
	for _, c := range cols {
		if !m.IsDig(c) || len(c) > 4 || c[0] == '0' || m.Atoi(c) > m.MaxCols {
			panic(bz.Invalid("不正な値です", CodeBadKeyColumns))
		}
		n := m.Atoi(c)
		for _, x := range out {
			if x == n {
				panic(bz.Invalid("不正な値です", CodeBadKeyColumns))
			}
		}
		out = append(out, n)
	}
	return out
}

// tupKey は文字列の組を 1 つの文字列にする（長さつきなので衝突しない）。
func tupKey(xs []string) string {
	var b strings.Builder
	for _, x := range xs {
		b.WriteString(strconv.Itoa(len(x)))
		b.WriteByte(':')
		b.WriteString(x)
	}
	return b.String()
}

// ---- 行の間の検査

var rowKinds = []string{"le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany"}

type rowRule struct {
	kind  string
	cols  []int
	extra string
}

func prepRowRules(rr [][]string) []rowRule {
	if len(rr) > 10000 {
		panic(bz.RangeErr("範囲の外です", CodeTooManyRules))
	}
	var out []rowRule
	for idx, r := range rr {
		w := "rules:" + strconv.Itoa(idx+1)
		col := func(x string) int {
			if !m.IsDig(x) || len(x) > 4 || x[0] == '0' || m.Atoi(x) > m.MaxCols {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			return m.Atoi(x)
		}
		found := false
		if len(r) > 0 {
			for _, k := range rowKinds {
				if r[0] == k {
					found = true
				}
			}
		}
		if !found {
			panic(bz.InvalidW(w, "", CodeBadRuleRow))
		}
		k := r[0]
		switch k {
		case "le", "lt", "eq", "ne":
			if (len(r) != 3 && len(r) != 4) || (len(r) == 4 && r[3] != "n" && r[3] != "d" && r[3] != "s") {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			extra := "n"
			if len(r) == 4 {
				extra = r[3]
			}
			out = append(out, rowRule{k, []int{col(r[1]), col(r[2])}, extra})
		case "sumeq":
			if len(r) < 3 {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			cs := make([]int, 0, len(r)-1)
			for _, x := range r[1:] {
				cs = append(cs, col(x))
			}
			out = append(out, rowRule{k, cs, ""})
		case "prodeq":
			if len(r) != 4 {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			cs := make([]int, 0, 3)
			for _, x := range r[1:] {
				cs = append(cs, col(x))
			}
			out = append(out, rowRule{k, cs, ""})
		case "reqif":
			if len(r) != 4 {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			out = append(out, rowRule{k, []int{col(r[1]), col(r[3])}, r[2]})
		default:
			if len(r) < 3 {
				panic(bz.InvalidW(w, "", CodeBadRuleRow))
			}
			cs := make([]int, 0, len(r)-1)
			for _, x := range r[1:] {
				cs = append(cs, col(x))
			}
			out = append(out, rowRule{k, cs, ""})
		}
	}
	return out
}

// cmpVal は比べるための値（数・日付・文字列のどれか）。
type cmpVal struct {
	d m.Dec
	s string
}

func readCmp(v, t string) (cmpVal, bool) {
	switch t {
	case "n":
		var d m.Dec
		if e := m.Try(func() { d = m.ReadNumber(v, 0) }); e != nil {
			return cmpVal{}, false
		}
		return cmpVal{d: d}, true
	case "d":
		s, ok := dateISO(v)
		return cmpVal{s: s}, ok
	}
	return cmpVal{s: v}, true
}

func cmpVals(a, b cmpVal, t string) int {
	if t == "n" {
		return m.DecCmp(a.d, b.d)
	}
	switch {
	case a.s > b.s:
		return 1
	case a.s < b.s:
		return -1
	}
	return 0
}

// TableCheck は表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語・値）を返す。
func TableCheck(table, rs [][]string, options string) (r [][]string, err error) {
	r, err = tableCheckRaw(table, rs, options)
	if err != nil {
		err = comcodes.Look(err, lookTableCheck, table, rs, options)
	}
	return
}

// tableCheckRaw は TableCheck の本体（エラーの文に「見る引数」を付ける前）。
func tableCheckRaw(table, rs [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	header, trim, nulls, allf, maxe := optsCheck(options)
	cols := prepRules(rs)
	m.CheckTable(table)
	colList := make([]int, 0, len(cols))
	for c := range cols {
		colList = append(colList, c)
	}
	sort.Ints(colList)
	out := [][]string{}
	for idx, row := range table {
		ri := idx + 1
		if header && ri == 1 {
			continue
		}
		for _, col := range colList {
			raw := m.Cell(row, col)
			v := raw
			if trim {
				v = m.Strip(raw)
			}
			var blank bool
			if nulls {
				blank = m.IsBlank(v)
			} else {
				blank = m.Strip(v) == ""
			}
			for _, rp := range cols[col] {
				code := rules[rp.kind].code
				var bad bool
				if rp.kind == "required" {
					bad = blank
				} else if blank {
					continue
				} else {
					bad = !runRuleSafe(func() bool { return rules[rp.kind].fn(v, rp.p) })
				}
				if bad {
					out = append(out, []string{strconv.Itoa(ri), strconv.Itoa(col), strconv.Itoa(code), reasons[code], raw})
					if len(out) >= maxe {
						return out, nil
					}
					if !allf {
						break
					}
					if rp.kind == "required" {
						break
					}
				}
			}
		}
	}
	return out, nil
}

func normNum(s string) string {
	s = strings.TrimLeft(s, "0")
	if s == "" {
		return "0"
	}
	return s
}

// TableSummary は誤りの一覧を理由ごとに数える。
func TableSummary(errors [][]string) (r [][]string, err error) {
	r, err = tableSummaryRaw(errors)
	if err != nil {
		err = comcodes.Look(err, lookTableSummary, errors)
	}
	return
}

// tableSummaryRaw は TableSummary の本体（エラーの文に「見る引数」を付ける前）。
func tableSummaryRaw(errors [][]string) (r [][]string, err error) {
	defer bz.Catch(&err)
	for _, row := range errors {
		if len(row) != 5 {
			panic(bz.ShapeErr("表の列の数が違います")) // 誤りの一覧は 行|列|番号|理由|値 の 5 列
		}
	}
	cnt := map[string]int{}
	for _, row := range errors {
		if !m.IsDig(row[2]) {
			panic(bz.Invalid("不正な値です", CodeBadErrorList))
		}
		cnt[normNum(row[2])]++
	}
	keys := make([]string, 0, len(cnt))
	for k := range cnt {
		keys = append(keys, k)
	}
	sort.Slice(keys, func(i, j int) bool {
		if len(keys[i]) != len(keys[j]) {
			return len(keys[i]) < len(keys[j])
		}
		return keys[i] < keys[j]
	})
	out := [][]string{}
	for _, k := range keys {
		name := ""
		if len(k) <= 9 {
			name = reasons[m.Atoi(k)]
		}
		out = append(out, []string{k, name, strconv.Itoa(cnt[k])})
	}
	return out, nil
}

// TableFindDuplicates はキーの重複を見つける。
func TableFindDuplicates(table [][]string, keys []string, options string) (r [][]string, err error) {
	r, err = tableFindDuplicatesRaw(table, keys, options)
	if err != nil {
		err = comcodes.Look(err, lookTableFindDuplicates, table, keys, options)
	}
	return
}

// tableFindDuplicatesRaw は TableFindDuplicates の本体（エラーの文に「見る引数」を付ける前）。
func tableFindDuplicatesRaw(table [][]string, keys []string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(options, []string{"header", "fold", "skip_blank"})
	header := m.OptInt(o, "header", 0, 1, 0) == 1
	fold := m.OptInt(o, "fold", 0, 7, 0)
	skip := m.OptInt(o, "skip_blank", 0, 1, 0) == 1
	kc := keyCols(keys)
	seen := map[string]int{}
	out := [][]string{}
	for _, row := range m.DataRows(table, header) {
		cs := make([]string, len(kc))
		for i, c := range kc {
			cs[i] = m.Cell(row.Row, c)
		}
		if skip && allBlank(cs) {
			continue
		}
		fk := make([]string, len(cs))
		for i, x := range cs {
			fk[i] = m.FoldKey(x, fold)
		}
		k := tupKey(fk)
		if first, ok := seen[k]; ok {
			out = append(out, append([]string{strconv.Itoa(row.N), strconv.Itoa(first)}, cs...))
		} else {
			seen[k] = row.N
		}
	}
	return out, nil
}

func allBlank(xs []string) bool {
	for _, x := range xs {
		if m.Strip(x) != "" {
			return false
		}
	}
	return true
}

func joinInts(xs []int, sep string) string {
	s := make([]string, len(xs))
	for i, x := range xs {
		s[i] = strconv.Itoa(x)
	}
	return strings.Join(s, sep)
}

// TableCheckRef はコードが別の表にあるか調べる（参照の検査）。
func TableCheckRef(table [][]string, cols []string, ref [][]string, refcols []string, options string) (r [][]string, err error) {
	r, err = tableCheckRefRaw(table, cols, ref, refcols, options)
	if err != nil {
		err = comcodes.Look(err, lookTableCheckRef, table, cols, ref, refcols, options)
	}
	return
}

// tableCheckRefRaw は TableCheckRef の本体（エラーの文に「見る引数」を付ける前）。
func tableCheckRefRaw(table [][]string, cols []string, ref [][]string, refcols []string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(options, []string{"header", "ref_header", "fold", "skip_blank"})
	header := m.OptInt(o, "header", 0, 1, 0) == 1
	rheader := m.OptInt(o, "ref_header", 0, 1, 0) == 1
	fold := m.OptInt(o, "fold", 0, 7, 0)
	skip := m.OptInt(o, "skip_blank", 0, 1, 1) == 1
	kc, rc := keyCols(cols), keyCols(refcols)
	if len(kc) != len(rc) {
		panic(bz.Invalid("不正な値です", CodeKeyColumnCountMismatch))
	}
	keys := map[string]bool{}
	for _, row := range m.DataRows(ref, rheader) {
		fk := make([]string, len(rc))
		for i, c := range rc {
			fk[i] = m.FoldKey(m.Cell(row.Row, c), fold)
		}
		keys[tupKey(fk)] = true
	}
	out := [][]string{}
	for _, row := range m.DataRows(table, header) {
		cs := make([]string, len(kc))
		for i, c := range kc {
			cs[i] = m.Cell(row.Row, c)
		}
		if skip && allBlank(cs) {
			continue
		}
		fk := make([]string, len(cs))
		for i, x := range cs {
			fk[i] = m.FoldKey(x, fold)
		}
		if !keys[tupKey(fk)] {
			out = append(out, []string{strconv.Itoa(row.N), joinInts(kc, "+"), "191", reasons[191], strings.Join(cs, ",")})
		}
	}
	return out, nil
}

// TableCheckRows は行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。
func TableCheckRows(table, rr [][]string, options string) (r [][]string, err error) {
	r, err = tableCheckRowsRaw(table, rr, options)
	if err != nil {
		err = comcodes.Look(err, lookTableCheckRows, table, rr, options)
	}
	return
}

// tableCheckRowsRaw は TableCheckRows の本体（エラーの文に「見る引数」を付ける前）。
func tableCheckRowsRaw(table, rr [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(options, []string{"header", "trim"})
	header := m.OptInt(o, "header", 0, 1, 0) == 1
	trim := m.OptInt(o, "trim", 0, 1, 0) == 1
	rrules := prepRowRules(rr)
	out := [][]string{}
	for _, row := range m.DataRows(table, header) {
		for _, rl := range rrules {
			vals := make([]string, len(rl.cols))
			for i, c := range rl.cols {
				v := m.Cell(row.Row, c)
				if trim {
					v = m.Strip(v)
				}
				vals[i] = v
			}
			emit := func(code int) {
				out = append(out, []string{strconv.Itoa(row.N), joinInts(rl.cols, "+"), strconv.Itoa(code), reasons[code], strings.Join(vals, ",")})
			}
			switch rl.kind {
			case "le", "lt", "eq", "ne":
				a, b := vals[0], vals[1]
				if m.Strip(a) == "" || m.Strip(b) == "" {
					continue
				}
				x, okx := readCmp(a, rl.extra)
				y, oky := readCmp(b, rl.extra)
				if !okx || !oky {
					emit(185)
					continue
				}
				c := cmpVals(x, y, rl.extra)
				bad, code := false, 0
				switch rl.kind {
				case "le":
					bad, code = c > 0, 181
				case "lt":
					bad, code = c >= 0, 182
				case "eq":
					bad, code = c != 0, 183
				default:
					bad, code = c == 0, 184
				}
				if bad {
					emit(code)
				}
			case "sumeq":
				if m.Strip(vals[0]) == "" {
					continue
				}
				var tot m.Dec
				var parts []m.Dec
				if e := m.Try(func() {
					tot = m.ReadNumber(vals[0], 0)
					for _, v := range vals[1:] {
						if m.Strip(v) != "" {
							parts = append(parts, m.ReadNumber(v, 0))
						}
					}
				}); e != nil {
					emit(185)
					continue
				}
				s, sc := m.SumScaled(append(parts, m.Dec{V: big.NewInt(0), S: 0}), false)
				if m.DecCmp(tot, m.Dec{V: s, S: sc}) != 0 {
					emit(186)
				}
			case "prodeq":
				blank := false
				for _, v := range vals {
					if m.Strip(v) == "" {
						blank = true
					}
				}
				if blank {
					continue
				}
				var tot, a, b m.Dec
				if e := m.Try(func() {
					tot = m.ReadNumber(vals[0], 0)
					a = m.ReadNumber(vals[1], 0)
					b = m.ReadNumber(vals[2], 0)
				}); e != nil {
					emit(185)
					continue
				}
				if m.DecCmp(tot, m.Dec{V: new(big.Int).Mul(a.V, b.V), S: a.S + b.S}) != 0 {
					emit(187)
				}
			case "reqif":
				if vals[0] == rl.extra && m.Strip(vals[1]) == "" {
					emit(188)
				}
			default:
				if allBlank(vals) {
					emit(189)
				}
			}
		}
	}
	return out, nil
}

// TableCheckSum は合計が明細の和と合うか調べる。
func TableCheckSum(detail, totals [][]string, spec string) (r [][]string, err error) {
	r, err = tableCheckSumRaw(detail, totals, spec)
	if err != nil {
		err = comcodes.Look(err, lookTableCheckSum, detail, totals, spec)
	}
	return
}

// tableCheckSumRaw は TableCheckSum の本体（エラーの文に「見る引数」を付ける前）。
func tableCheckSumRaw(detail, totals [][]string, spec string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := m.ParseOpts(spec, []string{"key", "value", "tkey", "tvalue", "header", "total_header", "trim"}, "key", "value", "tkey", "tvalue")
	var cs []int
	for _, name := range []string{"key", "value", "tkey", "tvalue"} {
		v := o[name]
		if !m.IsDig(v) || len(v) > 4 || v[0] == '0' || m.Atoi(v) > m.MaxCols {
			panic(bz.InvalidW(name, "", CodeBadSumColumn))
		}
		cs = append(cs, m.Atoi(v))
	}
	kcol, vcol, tkcol, tvcol := cs[0], cs[1], cs[2], cs[3]
	h := m.OptInt(o, "header", 0, 1, 0) == 1
	th := m.OptInt(o, "total_header", 0, 1, 0) == 1
	trim := m.OptInt(o, "trim", 0, 1, 0) == 1
	key := func(row []string, c int) string {
		v := m.Cell(row, c)
		if trim {
			return m.Strip(v)
		}
		return v
	}
	sums := map[string][]m.Dec{}
	var badRows []int
	detailRows := m.DataRows(detail, h)
	for _, row := range detailRows {
		k := key(row.Row, kcol)
		v := m.Cell(row.Row, vcol)
		if _, ok := sums[k]; !ok {
			sums[k] = []m.Dec{}
		}
		if m.Strip(v) == "" {
			continue
		}
		var d m.Dec
		if e := m.Try(func() { d = m.ReadNumber(v, 0) }); e != nil {
			badRows = append(badRows, row.N)
			continue
		}
		sums[k] = append(sums[k], d)
	}
	out203 := [][]string{}
	for _, ri := range badRows {
		out203 = append(out203, []string{strconv.Itoa(ri), strconv.Itoa(vcol), "203", reasons[203], m.Cell(detail[ri-1], vcol)})
	}
	tkeys := map[string]bool{}
	e201, t203 := [][]string{}, [][]string{}
	for _, row := range m.DataRows(totals, th) {
		k := key(row.Row, tkcol)
		tkeys[k] = true
		tv := m.Cell(row.Row, tvcol)
		if m.Strip(tv) == "" {
			continue
		}
		var t m.Dec
		if e := m.Try(func() { t = m.ReadNumber(tv, 0) }); e != nil {
			t203 = append(t203, []string{strconv.Itoa(row.N), strconv.Itoa(tvcol), "203", reasons[203], tv})
			continue
		}
		s, sc := m.SumScaled(append(append([]m.Dec{}, sums[k]...), m.Dec{V: big.NewInt(0), S: 0}), false)
		if m.DecCmp(t, m.Dec{V: s, S: sc}) != 0 {
			e201 = append(e201, []string{strconv.Itoa(row.N), strconv.Itoa(tvcol), "201", reasons[201], tv + "/" + m.FmtDec(s, sc)})
		}
	}
	e202 := [][]string{}
	for _, row := range detailRows {
		if !tkeys[key(row.Row, kcol)] {
			e202 = append(e202, []string{strconv.Itoa(row.N), strconv.Itoa(kcol), "202", reasons[202], m.Cell(row.Row, kcol)})
		}
	}
	res := append(append(append(e201, e202...), out203...), t203...)
	return res, nil
}
