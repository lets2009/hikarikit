package migrate

import (
	"sort"
	"strconv"
	"strings"
	"time"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/dates"
	dt "mileage-techno.com/hikarikit/dates_text"
	"mileage-techno.com/hikarikit/internal/comcodes"
	"mileage-techno.com/hikarikit/nayose"
	"mileage-techno.com/hikarikit/number"
	"mileage-techno.com/hikarikit/text"
)

// pspec は変換の種類の引数 1 つの仕様。typ: "int"（下 lo・上 hi・既定 defI）・"str"（既定 defS・空を許すか）・"enum"（候補 cands・既定 defS）。
type pspec struct {
	typ        string
	lo, hi     int
	defI       int
	defS       string
	hasDef     bool
	allowEmpty bool
	cands      []string
}

func pI(lo, hi int, d ...int) pspec {
	p := pspec{typ: "int", lo: lo, hi: hi}
	if len(d) > 0 {
		p.defI, p.hasDef = d[0], true
	}
	return p
}

func pS(d ...string) pspec {
	p := pspec{typ: "str", allowEmpty: true}
	if len(d) > 0 {
		p.defS, p.hasDef = d[0], true
	}
	return p
}

func pSN(d ...string) pspec {
	p := pS(d...)
	p.allowEmpty = false
	return p
}

func pE(cands []string, d string) pspec {
	return pspec{typ: "enum", cands: cands, defS: d, hasDef: true}
}

// pv は正規化した引数 1 つ。
type pv struct {
	i int
	s string
}

type kindDef struct {
	spec  []pspec
	blank bool                          // 読み取りの種類か（空のゆれなら "" を返す）
	fn    func(t string, p []pv) string // nil は concat（apply だけ）
}

func parseDateOrd(t string) time.Time { return bz.Must(dt.ParseDate(Strip(t))) }

var kinds map[string]*kindDef

func init() {
	k := func(spec []pspec, blank bool, fn func(t string, p []pv) string) *kindDef {
		return &kindDef{spec, blank, fn}
	}
	kinds = map[string]*kindDef{
		"copy":  k(nil, false, func(t string, _ []pv) string { return t }),
		"trim":  k(nil, false, func(t string, _ []pv) string { return Strip(t) }),
		"const": k([]pspec{pS()}, false, func(_ string, p []pv) string { return p[0].s }),
		"default": k([]pspec{pS()}, false, func(t string, p []pv) string {
			if IsBlank(t) {
				return p[0].s
			}
			return t
		}),
		"blank": k(nil, false, func(t string, _ []pv) string {
			if IsBlank(t) {
				return ""
			}
			return t
		}),
		"upper": k(nil, false, func(t string, _ []pv) string {
			b := []byte(t)
			for i, c := range b {
				if c >= 'a' && c <= 'z' {
					b[i] = c - 32
				}
			}
			return string(b)
		}),
		"lower":  k(nil, false, func(t string, _ []pv) string { return AsciiLower(t) }),
		"substr": k([]pspec{pI(1, MaxLen), pI(0, MaxLen)}, false, func(t string, p []pv) string { return substr(t, p[0].i, p[1].i) }),
		"split":  k([]pspec{pSN(), pI(1, MaxLen)}, false, func(t string, p []pv) string { return splitPart(t, p[0].s, p[1].i) }),
		"pad": k([]pspec{pI(0, MaxLen), pS("0"), pE([]string{"L", "R"}, "L")}, false, func(t string, p []pv) string {
			side := 1
			if p[2].s == "L" {
				side = 0
			}
			return pad(t, p[0].i, p[1].s, side)
		}),
		"replace": k([]pspec{pSN(), pS()}, false, func(t string, p []pv) string { return strings.ReplaceAll(t, p[0].s, p[1].s) }),
		"digits": k(nil, false, func(t string, _ []pv) string {
			var b strings.Builder
			for _, c := range bizcore.FullwidthASCIIToHalf(t) {
				if c >= '0' && c <= '9' {
					b.WriteRune(c)
				}
			}
			return b.String()
		}),
		"fit": k([]pspec{pI(1, MaxLen), pE([]string{"chars", "cp932", "utf8"}, "chars"), pE([]string{"cut", "error"}, "cut")}, false,
			func(t string, p []pv) string {
				return fitText(t, p[0].i, indexOf([]string{"chars", "cp932", "utf8"}, p[1].s), indexOf([]string{"cut", "error"}, p[2].s))
			}),
		"bool": k([]pspec{pS("true"), pS("false")}, true, func(t string, p []pv) string {
			if b := ParseBool(t); b != nil && *b {
				return p[0].s
			}
			return p[1].s
		}),
		"number": k([]pspec{pI(0, 2, 0)}, true, func(t string, p []pv) string {
			d := ReadNumber(t, p[0].i)
			return FmtDec(d.V, d.S)
		}),
		"scale":   k([]pspec{pI(0, 18), pI(0, 3, 1)}, true, func(t string, p []pv) string { return setScale(t, p[0].i, p[1].i) }),
		"decimal": k([]pspec{pI(1, 38), pI(0, 38), pI(0, 3, 1)}, true, func(t string, p []pv) string { return fitDecimal(t, p[0].i, p[1].i, p[2].i) }),
		"int": k([]pspec{pE([]string{"8", "16", "32", "64"}, "64"), pE([]string{"0", "1"}, "1")}, true, func(t string, p []pv) string {
			b, _ := strconv.Atoi(p[0].s)
			return fitInt(t, b, p[1].s == "1")
		}),
		"date": k(nil, true, func(t string, _ []pv) string { return parseDateOrd(t).Format("2006-01-02") }),
		"wareki": k(nil, true, func(t string, _ []pv) string {
			return Lib(dates.Parse(Strip(t))).Format("2006-01-02")
		}),
		"date_format": k([]pspec{pSN()}, true, func(t string, p []pv) string {
			return bz.Must(dt.FormatDate(parseDateOrd(t), p[0].s))
		}),
		"year_month": k(nil, true, func(t string, _ []pv) string { return bz.Must(dt.ParseYearMonth(Strip(t))) }),
		"wareki_format": k([]pspec{pI(0, 3, 0)}, true, func(t string, p []pv) string {
			d := parseDateOrd(t)
			return Lib(dates.FormatStyle(d, dates.Style(p[0].i)))
		}),
		"hankaku":   k([]pspec{pI(0, 15, 15)}, false, func(t string, p []pv) string { return text.ToHankaku(t, p[0].i) }),
		"zenkaku":   k([]pspec{pI(0, 15, 15)}, false, func(t string, p []pv) string { return text.ToZenkaku(t, p[0].i) }),
		"hira2kata": k(nil, false, func(t string, _ []pv) string { return text.HiraganaToKatakana(t) }),
		"kata2hira": k(nil, false, func(t string, _ []pv) string { return text.KatakanaToHiragana(t) }),
		"nayose_text": k([]pspec{pI(0, 255, 63)}, false, func(t string, p []pv) string {
			return Lib(nayose.NormalizeText(t, p[0].i))
		}),
		"nayose_company": k([]pspec{pI(0, 255, 63), pI(0, 2, 0)}, false, func(t string, p []pv) string {
			return Lib(nayose.NormalizeCompany(t, p[0].i, p[1].i))
		}),
		"nayose_person": k([]pspec{pI(0, 255, 63)}, false, func(t string, p []pv) string {
			return Lib(nayose.NormalizePerson(t, p[0].i))
		}),
		"nayose_kana": k([]pspec{pI(0, 255, 63)}, false, func(t string, p []pv) string {
			return Lib(nayose.NormalizeKana(t, p[0].i))
		}),
		"nayose_address": k([]pspec{pI(0, 255, 63)}, false, func(t string, p []pv) string {
			return Lib(nayose.NormalizeAddress(t, p[0].i))
		}),
		"kanji":          k(nil, false, func(t string, _ []pv) string { return nayose.StandardKanji(t) }),
		"phone":          k(nil, true, func(t string, _ []pv) string { return Lib(number.FormatPhone(Strip(t))) }),
		"postal":         k(nil, true, func(t string, _ []pv) string { return Lib(number.FormatPostalCode(Strip(t))) }),
		"cp932_safe":     k(nil, false, func(t string, _ []pv) string { return text.ToCp932Safe(t) }),
		"code_normalize": k(nil, false, func(t string, _ []pv) string { return number.Normalize(t) }),
		"concat":         k([]pspec{pS("")}, false, nil), // 複数の元の列をつなぐ（apply だけ）
	}
}

// indexOf は s の位置（呼ぶ側は、決まった名前の列だけを渡す）。
func indexOf(xs []string, s string) int {
	for i, x := range xs {
		if x == s {
			return i
		}
	}
	return -1
}

// normParams は引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID。
func normParams(kind string, params []string) []pv {
	kd, ok := kinds[kind]
	if !ok {
		panic(bz.Invalid("不正な値です", CodeBadParam))
	}
	if len(params) > len(kd.spec) {
		panic(bz.Invalid("不正な値です", CodeBadParam))
	}
	out := make([]pv, 0, len(kd.spec))
	for i, sp := range kd.spec {
		if i < len(params) {
			p := params[i]
			switch sp.typ {
			case "int":
				if !IsDig(p) || len(p) > 9 {
					panic(bz.Invalid("不正な値です", CodeBadParam))
				}
				n := atoi(p)
				if n < sp.lo || n > sp.hi {
					panic(bz.Invalid("不正な値です", CodeBadParam))
				}
				out = append(out, pv{i: n})
			case "enum":
				if !inList(sp.cands, p) {
					panic(bz.Invalid("不正な値です", CodeBadParam))
				}
				out = append(out, pv{s: p})
			default:
				if p == "" && !sp.allowEmpty {
					panic(bz.Invalid("不正な値です", CodeBadParam))
				}
				out = append(out, pv{s: p})
			}
		} else {
			if !sp.hasDef {
				panic(bz.Invalid("不正な値です", CodeBadParam))
			}
			switch sp.typ {
			case "int":
				out = append(out, pv{i: sp.defI})
			default:
				out = append(out, pv{s: sp.defS})
			}
		}
	}
	if kind == "decimal" && out[1].i > out[0].i {
		panic(bz.Invalid("不正な値です", CodeBadParam))
	}
	return out
}

func convertValue(text, kind string, params []string) string {
	p := normParams(kind, params)
	kd := kinds[kind]
	if kd.fn == nil {
		panic(bz.Invalid("不正な値です", CodeConcatNeedsTable))
	}
	if kd.blank && IsBlank(text) {
		return ""
	}
	return kd.fn(text, p)
}

type rule struct {
	name   string
	srcs   []int
	kind   string
	params []pv
}

// prepDefs は定義の表 `新しい列の名前|元の列|種類|引数…` を検査する。
func prepDefs(defs [][]string, ncols int) []rule {
	if len(defs) > MaxCols {
		panic(bz.RangeErr("範囲の外です", CodeTooManyRules))
	}
	if len(defs) == 0 {
		panic(bz.InvalidW("defs:0", "", CodeEmptyDefs))
	}
	rules := make([]rule, 0, len(defs))
	for idx, r := range defs {
		w := "defs:" + strconv.Itoa(idx+1)
		if len(r) < 3 {
			panic(bz.InvalidW(w, "", CodeBadDefRow))
		}
		name, src, kind := r[0], r[1], r[2]
		if _, ok := kinds[kind]; !ok {
			panic(bz.InvalidW(w, "", CodeBadDefRow))
		}
		var srcs []int
		if src == "0" {
			if kind != "const" {
				panic(bz.InvalidW(w, "", CodeBadDefRow))
			}
		} else {
			parts := strings.Split(src, "+")
			if len(parts) > 1 && kind != "concat" {
				panic(bz.InvalidW(w, "", CodeBadDefRow))
			}
			for _, p := range parts {
				if !IsDig(p) || len(p) > 4 || p[0] == '0' || atoi(p) > MaxCols {
					panic(bz.InvalidW(w, "", CodeBadDefSource))
				}
				if ncols > 0 && atoi(p) > ncols {
					panic(bz.InvalidW(w, "", CodeBadDefSource))
				}
				srcs = append(srcs, atoi(p))
			}
			if len(parts) > MaxLen {
				panic(bz.InvalidW(w, "", CodeBadDefSource))
			}
		}
		var params []pv
		if err := Try(func() { params = normParams(kind, r[3:]) }); err != nil {
			panic(bz.InvalidW(w, "", codeOf(err))) // 引数の誤りの番号を引き継ぐ
		}
		rules = append(rules, rule{name, srcs, kind, params})
	}
	return rules
}

func applyRule(row []string, r rule) string {
	if r.kind == "concat" {
		parts := make([]string, len(r.srcs))
		for i, c := range r.srcs {
			parts[i] = Cell(row, c)
		}
		return strings.Join(parts, r.params[0].s)
	}
	t := ""
	if len(r.srcs) > 0 {
		t = Cell(row, r.srcs[0])
	}
	kd := kinds[r.kind]
	if kd.blank && IsBlank(t) {
		return ""
	}
	return kd.fn(t, r.params)
}

func convertTable(table [][]string, rules []rule, header bool, onError int, errs *[][]string) [][]string {
	CheckTable(table)
	out := [][]string{}
	if header && len(table) > 0 {
		h := make([]string, len(rules))
		for i, r := range rules {
			h[i] = r.name
		}
		out = append(out, h)
	}
	for idx, row := range table {
		ri := idx + 1
		if header && ri == 1 {
			continue
		}
		nw := []string{}
		for ki, r := range rules {
			k := ki + 1
			var v string
			if e := Try(func() { v = applyRule(row, r) }); e != nil {
				if errs != nil {
					src := ""
					if len(r.srcs) > 0 {
						src = Cell(row, r.srcs[0])
					}
					*errs = append(*errs, []string{strconv.Itoa(ri), strconv.Itoa(k), r.name, CodeOf(e), src})
				}
				if errs == nil && onError == 0 {
					panic(At(e, strconv.Itoa(ri)+":"+strconv.Itoa(k)))
				}
				if onError == 2 && len(r.srcs) > 0 {
					nw = append(nw, Cell(row, r.srcs[0]))
				} else {
					nw = append(nw, "")
				}
				continue
			}
			nw = append(nw, v)
		}
		out = append(out, nw)
	}
	return out
}

func convOpts(options string) (bool, int) {
	o := ParseOpts(options, []string{"header", "on_error"})
	return OptInt(o, "header", 0, 1, 0) == 1, OptInt(o, "on_error", 0, 2, 0)
}

// ---- 桁あふれ・文字数あふれの検出

var limitKinds = map[string]int{"chars": 1, "cp932": 1, "utf8": 1, "decimal": 2, "int": 2}

type limit struct {
	col  int
	kind string
	a    []int
}

func prepLimits(limits [][]string) []limit {
	if len(limits) > MaxCols {
		panic(bz.RangeErr("範囲の外です", CodeTooManyRules))
	}
	out := make([]limit, 0, len(limits))
	for idx, r := range limits {
		w := "limits:" + strconv.Itoa(idx+1)
		if len(r) < 3 || !IsDig(r[0]) || len(r[0]) > 4 || r[0][0] == '0' || atoi(r[0]) > MaxCols {
			panic(bz.InvalidW(w, "", CodeBadLimitRow))
		}
		k := r[1]
		n, ok := limitKinds[k]
		if !ok || len(r) != 2+n {
			panic(bz.InvalidW(w, "", CodeBadLimitRow))
		}
		for _, x := range r[2:] {
			if !IsDig(x) || len(x) > 9 {
				panic(bz.InvalidW(w, "", CodeBadLimitRow))
			}
		}
		a := make([]int, 0, len(r)-2)
		for _, x := range r[2:] {
			a = append(a, atoi(x))
		}
		switch k {
		case "chars", "cp932", "utf8":
			if a[0] < 1 || a[0] > MaxLen {
				panic(bz.InvalidW(w, "", CodeBadLimitRow))
			}
		case "decimal":
			if !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0]) {
				panic(bz.InvalidW(w, "", CodeBadLimitRow))
			}
		default: // "int"（limitKinds は 4 種類だけ）
			if !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1)) {
				panic(bz.InvalidW(w, "", CodeBadLimitRow))
			}
		}
		out = append(out, limit{atoi(r[0]), k, a})
	}
	return out
}

// ConvertValue は値を 1 つ、名前で選んだ変換にかける。
func ConvertValue(text, kind string, params []string) (r string, err error) {
	r, err = convertValueRaw(text, kind, params)
	if err != nil {
		err = comcodes.Look(err, lookConvertValue, text, kind, params)
	}
	return
}

// convertValueRaw は ConvertValue の本体（エラーの文に「見る引数」を付ける前）。
func convertValueRaw(text, kind string, params []string) (r string, err error) {
	defer bz.Catch(&err)
	return convertValue(text, kind, params), nil
}

// ConvertKinds は変換の種類の一覧（名前の昇順）。
func ConvertKinds() (r []string, err error) {
	defer bz.Catch(&err)
	r = make([]string, 0, len(kinds))
	for k := range kinds {
		r = append(r, k)
	}
	sort.Strings(r)
	return r, nil
}

// ConvertApply は表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する。
func ConvertApply(table, defs [][]string, options string) (r [][]string, err error) {
	r, err = convertApplyRaw(table, defs, options)
	if err != nil {
		err = comcodes.Look(err, lookConvertApply, table, defs, options)
	}
	return
}

// convertApplyRaw は ConvertApply の本体（エラーの文に「見る引数」を付ける前）。
func convertApplyRaw(table, defs [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	header, onError := convOpts(options)
	rules := prepDefs(defs, Width(table))
	return convertTable(table, rules, header, onError, nil), nil
}

// ConvertCheckDefs は変換の定義の誤りを調べる。
func ConvertCheckDefs(defs [][]string, ncols int) (r int, err error) {
	r, err = convertCheckDefsRaw(defs, ncols)
	if err != nil {
		err = comcodes.Look(err, lookConvertCheckDefs, defs, ncols)
	}
	return
}

// convertCheckDefsRaw は ConvertCheckDefs の本体（エラーの文に「見る引数」を付ける前）。
func convertCheckDefsRaw(defs [][]string, ncols int) (r int, err error) {
	defer bz.Catch(&err)
	if ncols < 0 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	return len(prepDefs(defs, ncols)), nil
}

// ConvertErrors は変換で誤りになったセルの一覧（移行の報告書の材料）。
func ConvertErrors(table, defs [][]string, options string) (r [][]string, err error) {
	r, err = convertErrorsRaw(table, defs, options)
	if err != nil {
		err = comcodes.Look(err, lookConvertErrors, table, defs, options)
	}
	return
}

// convertErrorsRaw は ConvertErrors の本体（エラーの文に「見る引数」を付ける前）。
func convertErrorsRaw(table, defs [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	header, _ := convOpts(options)
	rules := prepDefs(defs, Width(table))
	errs := [][]string{}
	convertTable(table, rules, header, 1, &errs)
	return errs, nil
}

// ConvertApplyColumn は表の 1 列だけを変換する。
func ConvertApplyColumn(table [][]string, col int, kind string, params []string, options string) (r [][]string, err error) {
	r, err = convertApplyColumnRaw(table, col, kind, params, options)
	if err != nil {
		err = comcodes.Look(err, lookConvertApplyColumn, table, col, kind, params, options)
	}
	return
}

// convertApplyColumnRaw は ConvertApplyColumn の本体（エラーの文に「見る引数」を付ける前）。
func convertApplyColumnRaw(table [][]string, col int, kind string, params []string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	header, onError := convOpts(options)
	NeedCol(col)
	normParams(kind, params)
	if kinds[kind].fn == nil {
		panic(bz.Invalid("不正な値です", CodeConcatNeedsTable))
	}
	CheckTable(table)
	out := make([][]string, 0, len(table))
	for idx, src := range table {
		ri := idx + 1
		row := append([]string(nil), src...)
		if !(header && ri == 1) {
			t := Cell(row, col)
			var v string
			if e := Try(func() { v = convertValue(t, kind, params) }); e != nil {
				if onError == 0 {
					panic(At(e, strconv.Itoa(ri)+":"+strconv.Itoa(col)))
				}
				if onError == 2 {
					v = t
				} else {
					v = ""
				}
			}
			for len(row) < col {
				row = append(row, "")
			}
			row[col-1] = v
		}
		out = append(out, row)
	}
	return out, nil
}

// ConvertFindOverflow は桁あふれ・文字数あふれのセルを探す。
func ConvertFindOverflow(table, limits [][]string, options string) (r [][]string, err error) {
	r, err = convertFindOverflowRaw(table, limits, options)
	if err != nil {
		err = comcodes.Look(err, lookConvertFindOverflow, table, limits, options)
	}
	return
}

// convertFindOverflowRaw は ConvertFindOverflow の本体（エラーの文に「見る引数」を付ける前）。
func convertFindOverflowRaw(table, limits [][]string, options string) (r [][]string, err error) {
	defer bz.Catch(&err)
	o := ParseOpts(options, []string{"header"})
	header := OptInt(o, "header", 0, 1, 0) == 1
	lim := prepLimits(limits)
	CheckTable(table)
	out := [][]string{}
	for idx, row := range table {
		ri := idx + 1
		if header && ri == 1 {
			continue
		}
		for _, l := range lim {
			t := Cell(row, l.col)
			k := l.kind
			if IsBlank(t) && (k == "decimal" || k == "int") {
				continue
			}
			if t == "" && (k == "chars" || k == "cp932" || k == "utf8") {
				continue
			}
			rs, cs := strconv.Itoa(ri), strconv.Itoa(l.col)
			switch k {
			case "chars", "cp932", "utf8":
				unit := indexOf([]string{"chars", "cp932", "utf8"}, k)
				var n int
				if e := Try(func() { n = TextLength(t, unit) }); e != nil {
					out = append(out, []string{rs, cs, k, "-", strconv.Itoa(l.a[0])})
					continue
				}
				if n > l.a[0] {
					out = append(out, []string{rs, cs, k, strconv.Itoa(n), strconv.Itoa(l.a[0])})
				}
			case "decimal":
				if e := Try(func() { fitDecimal(t, l.a[0], l.a[1], 0) }); e != nil {
					out = append(out, []string{rs, cs, k, t, strconv.Itoa(l.a[0]) + "," + strconv.Itoa(l.a[1])})
				}
			default:
				if e := Try(func() { fitInt(t, l.a[0], l.a[1] == 1) }); e != nil {
					p := "u"
					if l.a[1] == 1 {
						p = "s"
					}
					out = append(out, []string{rs, cs, k, t, p + strconv.Itoa(l.a[0])})
				}
			}
		}
	}
	return out, nil
}
