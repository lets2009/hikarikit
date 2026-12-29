package validate

import (
	"errors"
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	dt "mileage-techno.com/hikarikit/dates_text"
	"mileage-techno.com/hikarikit/internal/comcodes"
	m "mileage-techno.com/hikarikit/migrate"
	"mileage-techno.com/hikarikit/number"
)

// 理由の番号と日本語。
var reasons = map[int]string{
	101: "必須項目が空です",
	111: "整数ではありません",
	112: "小数の形（桁数・小数点以下の桁数）が違います",
	113: "日付として読めません",
	114: "時刻として読めません",
	115: "年月として読めません",
	116: "真偽の値として読めません",
	117: "郵便番号の形ではありません",
	118: "電話番号として読めません",
	119: "メールアドレスの形ではありません",
	120: "使えない文字が含まれています",
	121: "CP932 で表せない文字が含まれています",
	131: "個人番号として正しくありません",
	132: "法人番号として正しくありません",
	133: "適格請求書発行事業者の登録番号として正しくありません",
	134: "GTIN（JAN）として正しくありません",
	135: "検査数字（Luhn）が合いません",
	141: "長すぎます",
	142: "短すぎます",
	143: "長さが決まりと違います",
	151: "最小値より小さいです",
	152: "最大値より大きいです",
	153: "日付が早すぎます",
	154: "日付が遅すぎます",
	161: "形式（マスク）に合いません",
	162: "先頭が決まりと違います",
	163: "末尾が決まりと違います",
	171: "選べる値にありません",
	172: "使えない値です",
	181: "前の列が後の列より大きいです",
	182: "前の列が後の列以上です",
	183: "2 つの列が同じではありません",
	184: "2 つの列が同じです",
	185: "値を比べられません",
	186: "合計が各列の和と合いません",
	187: "合計が積と合いません",
	188: "条件の列が決まった値のとき、必須の列が空です",
	189: "どの列も空です（どれか 1 つは必要）",
	191: "参照先にありません",
	201: "合計が明細の和と合いません",
	202: "明細に対応する合計がありません",
	203: "金額として読めません",
}

// rparam は検査の種類の引数 1 つ（整数・文字列・小数のどれか）。
type rparam struct {
	i int
	s string
	d m.Dec
}

type rspec struct {
	typ    string // "int" "dec" "date" "mask" "str"
	lo, hi int
	def    int
	hasDef bool
	empty  bool // str で空を許すか
}

func ri(lo, hi int, d ...int) rspec {
	s := rspec{typ: "int", lo: lo, hi: hi}
	if len(d) > 0 {
		s.def, s.hasDef = d[0], true
	}
	return s
}

type ruleDef struct {
	spec []rspec
	list bool // in / notin: 引数が 1 個以上の可変長
	code int
	fn   func(v string, p []rparam) bool // required は nil
}

func lenOf(v string, unit int) (int, bool) {
	var n int
	if e := m.Try(func() { n = m.TextLength(v, unit) }); e != nil {
		return 0, false
	}
	return n, true
}

func dateISO(v string) (string, bool) {
	var s string
	if e := m.Try(func() { s = bz.Must(dt.ParseDate(m.Strip(v))).Format("2006-01-02") }); e != nil {
		return "", false
	}
	return s, true
}

func boolOK(v string) bool {
	ok := false
	if e := m.Try(func() { ok = m.ParseBool(v) != nil }); e != nil {
		return false
	}
	return ok
}

// numCmp は v を数に読んで bound と比べる（-1・0・1）。読めなければ ok=false。
func numCmp(v string, bound m.Dec) (int, bool) {
	var c int
	if e := m.Try(func() { c = m.DecCmp(m.ReadNumber(v, 0), bound) }); e != nil {
		return 0, false
	}
	return c, true
}

var rules map[string]*ruleDef

func init() {
	str := rspec{typ: "str"}
	rules = map[string]*ruleDef{
		"required": {nil, false, 101, nil},
		"int":      {nil, false, 111, func(v string, _ []rparam) bool { return isInteger(v) }},
		"decimal": {[]rspec{ri(1, 38), ri(0, 38)}, false, 112, func(v string, p []rparam) bool {
			return isDecimal(v, p[0].i, p[1].i)
		}},
		"date":      {[]rspec{ri(0, 2, 0)}, false, 113, func(v string, p []rparam) bool { return isDate(v, p[0].i) }},
		"time":      {[]rspec{ri(0, 2, 0)}, false, 114, func(v string, p []rparam) bool { return isTime(v, p[0].i) }},
		"yearmonth": {nil, false, 115, func(v string, _ []rparam) bool { return isYearMonth(v) }},
		"bool":      {nil, false, 116, func(v string, _ []rparam) bool { return boolOK(v) }},
		"postal":    {[]rspec{ri(0, 1, 0)}, false, 117, func(v string, p []rparam) bool { return isPostal(v, p[0].i) }},
		"phone":     {nil, false, 118, func(v string, _ []rparam) bool { return number.IsValidPhone(v) }},
		"email":     {[]rspec{ri(0, 1, 0)}, false, 119, func(v string, p []rparam) bool { return isEmail(v, p[0].i) }},
		"charset":   {[]rspec{ri(1, 2047)}, false, 120, func(v string, p []rparam) bool { return isCharset(v, p[0].i) }},
		"cp932": {nil, false, 121, func(v string, _ []rparam) bool {
			_, ok := lenOf(v, 1)
			return ok
		}},
		"mynumber": {nil, false, 131, func(v string, _ []rparam) bool { return number.IsValidMyNumber(v) }},
		"corpno":   {nil, false, 132, func(v string, _ []rparam) bool { return number.IsValidCorporateNumber(v) }},
		"invoice":  {nil, false, 133, func(v string, _ []rparam) bool { return number.IsValidInvoiceNumber(v) }},
		"gtin":     {nil, false, 134, func(v string, _ []rparam) bool { return number.IsValidGtin(v) }},
		"luhn":     {nil, false, 135, func(v string, _ []rparam) bool { return number.IsValidLuhn(v) }},
		"maxlen": {[]rspec{ri(0, m.MaxLen), ri(0, 2, 0)}, false, 141, func(v string, p []rparam) bool {
			n, ok := lenOf(v, p[1].i)
			return ok && n <= p[0].i
		}},
		"minlen": {[]rspec{ri(0, m.MaxLen), ri(0, 2, 0)}, false, 142, func(v string, p []rparam) bool {
			n, ok := lenOf(v, p[1].i)
			return ok && n >= p[0].i
		}},
		"len": {[]rspec{ri(0, m.MaxLen), ri(0, 2, 0)}, false, 143, func(v string, p []rparam) bool {
			n, ok := lenOf(v, p[1].i)
			return ok && n == p[0].i
		}},
		"min": {[]rspec{{typ: "dec"}}, false, 151, func(v string, p []rparam) bool {
			c, ok := numCmp(v, p[0].d)
			return ok && (c == 0 || c == 1)
		}},
		"max": {[]rspec{{typ: "dec"}}, false, 152, func(v string, p []rparam) bool {
			c, ok := numCmp(v, p[0].d)
			return ok && (c == -1 || c == 0)
		}},
		"datemin": {[]rspec{{typ: "date"}}, false, 153, func(v string, p []rparam) bool {
			s, ok := dateISO(v)
			return ok && s >= p[0].s
		}},
		"datemax": {[]rspec{{typ: "date"}}, false, 154, func(v string, p []rparam) bool {
			s, ok := dateISO(v)
			return ok && s <= p[0].s
		}},
		"mask":   {[]rspec{{typ: "mask"}}, false, 161, func(v string, p []rparam) bool { return matchesMask(v, p[0].s) }},
		"prefix": {[]rspec{str}, false, 162, func(v string, p []rparam) bool { return strings.HasPrefix(v, p[0].s) }},
		"suffix": {[]rspec{str}, false, 163, func(v string, p []rparam) bool { return strings.HasSuffix(v, p[0].s) }},
		"in": {nil, true, 171, func(v string, p []rparam) bool {
			for _, x := range p {
				if x.s == v {
					return true
				}
			}
			return false
		}},
		"notin": {nil, true, 172, func(v string, p []rparam) bool {
			for _, x := range p {
				if x.s == v {
					return false
				}
			}
			return true
		}},
	}
}

func normRuleParams(kind string, params []string) []rparam {
	rd, ok := rules[kind]
	if !ok {
		panic(bz.Invalid("不正な値です", CodeUnknownRule))
	}
	if rd.list {
		if len(params) == 0 {
			panic(bz.Invalid("不正な値です", CodeBadRuleParam))
		}
		out := make([]rparam, len(params))
		for i, p := range params {
			out[i] = rparam{s: p}
		}
		return out
	}
	if len(params) > len(rd.spec) {
		panic(bz.Invalid("不正な値です", CodeBadRuleParam))
	}
	out := make([]rparam, 0, len(rd.spec))
	for i, sp := range rd.spec {
		if i >= len(params) {
			if sp.typ == "int" && sp.hasDef {
				out = append(out, rparam{i: sp.def})
				continue
			}
			panic(bz.Invalid("不正な値です", CodeBadRuleParam))
		}
		p := params[i]
		switch sp.typ {
		case "dec":
			out = append(out, rparam{d: m.ReadNumber(p, 0)})
		case "date":
			if _, ok := dateParts(p, "-"); !ok {
				panic(bz.Invalid("不正な値です", CodeBadRuleParam))
			}
			out = append(out, rparam{s: p})
		case "mask":
			maskParse(p)
			if p == "" {
				panic(bz.Invalid("不正な値です", CodeBadMask))
			}
			out = append(out, rparam{s: p})
		case "int":
			if !m.IsDig(p) || len(p) > 9 || m.Atoi(p) < sp.lo || m.Atoi(p) > sp.hi {
				panic(bz.Invalid("不正な値です", CodeBadRuleParam))
			}
			out = append(out, rparam{i: m.Atoi(p)})
		default:
			if p == "" && !sp.empty {
				panic(bz.Invalid("不正な値です", CodeBadRuleParam))
			}
			out = append(out, rparam{s: p})
		}
	}
	if kind == "decimal" && out[1].i > out[0].i {
		panic(bz.Invalid("不正な値です", CodeBadRuleParam))
	}
	return out
}

func prepRules(rs [][]string) map[int][]ruleP {
	if len(rs) > 10000 {
		panic(bz.RangeErr("範囲の外です", CodeTooManyRules))
	}
	cols := map[int][]ruleP{}
	for idx, r := range rs {
		w := "rules:" + strconv.Itoa(idx+1)
		if len(r) < 2 || !m.IsDig(r[0]) || len(r[0]) > 4 || r[0][0] == '0' || m.Atoi(r[0]) > m.MaxCols {
			panic(bz.InvalidW(w, "", CodeBadRuleRow))
		}
		var p []rparam
		if e := m.Try(func() { p = normRuleParams(r[1], r[2:]) }); e != nil {
			// !INVALID の誤りは番号を引き継ぐ。!RANGE・!PARSE（数の読み取り）は種類が変わるので、この行の番号にする
			code := CodeBadRuleRow
			if m.ErrKind(e) == "INVALID" {
				code = errCodeOf(e)
			}
			panic(bz.InvalidW(w, "", code))
		}
		c := m.Atoi(r[0])
		cols[c] = append(cols[c], ruleP{r[1], p})
	}
	return cols
}

type ruleP struct {
	kind string
	p    []rparam
}

// RuleReasons は理由の番号と日本語の一覧。
func RuleReasons() (r [][]string, err error) {
	defer bz.Catch(&err)
	ks := make([]int, 0, len(reasons))
	for k := range reasons {
		ks = append(ks, k)
	}
	sort.Ints(ks)
	out := make([][]string, len(ks))
	for i, k := range ks {
		out[i] = []string{strconv.Itoa(k), reasons[k]}
	}
	return out, nil
}

// runRuleSafe は検査の規則の本体 f を呼ぶ。手本（Python）に合わせて、f が誤りで panic したら不合格（false）にする。
func runRuleSafe(f func() bool) (ok bool) {
	_ = m.Try(func() { ok = f() })
	return ok
}

// RuleCheckValue は値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）。
func RuleCheckValue(text, kind string, params []string) (r int, err error) {
	r, err = ruleCheckValueRaw(text, kind, params)
	if err != nil {
		err = comcodes.Look(err, lookRuleCheckValue, text, kind, params)
	}
	return
}

// ruleCheckValueRaw は RuleCheckValue の本体（エラーの文に「見る引数」を付ける前）。
func ruleCheckValueRaw(text, kind string, params []string) (r int, err error) {
	defer bz.Catch(&err)
	p := normRuleParams(kind, params)
	if kind == "required" {
		if m.Strip(text) == "" {
			return 101, nil
		}
		return 0, nil
	}
	if m.Strip(text) == "" {
		return 0, nil
	}
	if runRuleSafe(func() bool { return rules[kind].fn(text, p) }) {
		return 0, nil
	}
	return rules[kind].code, nil
}

// RuleCheckRules は検査の定義の誤りを調べる。
func RuleCheckRules(rs [][]string) (r int, err error) {
	r, err = ruleCheckRulesRaw(rs)
	if err != nil {
		err = comcodes.Look(err, lookRuleCheckRules, rs)
	}
	return
}

// ruleCheckRulesRaw は RuleCheckRules の本体（エラーの文に「見る引数」を付ける前）。
func ruleCheckRulesRaw(rs [][]string) (r int, err error) {
	defer bz.Catch(&err)
	prepRules(rs)
	return len(rs), nil
}

// errCodeOf は errors.As で取れるエラー番号（無ければ空文字）。
func errCodeOf(err error) string {
	var c interface{ ErrorCode() string }
	if errors.As(err, &c) {
		return c.ErrorCode()
	}
	return ""
}
