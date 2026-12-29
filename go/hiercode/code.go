package hiercode

import (
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	"mileage-techno.com/hikarikit/tree"
)

var (
	seps       = []string{"", "-", ".", "/", "_", ":"}
	hcKnown    = []string{"widths", "sep", "pad", "chars"}
	levelMax   = 8
	widthMax   = 6
	totalMax   = 24
	alnumChars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
)

type cfg struct {
	w     []int
	sep   string
	pad   int
	alnum bool
	K     int
}

func newCfg(spec string) *cfg {
	sp := bz.ParseSpec(spec, hcKnown, []string{"widths"})
	c := &cfg{}
	ws := strings.Split(sp["widths"], ",")
	ok := len(ws) <= levelMax
	for _, w := range ws {
		if !(len(w) == 1 && w[0] >= '0' && w[0] <= '9') {
			ok = false
		}
	}
	if !ok {
		panic(bz.InvalidAt("widths", "widths の書き方が不正です", CodeBadWidths))
	}
	total := 0
	for _, w := range ws {
		v := int(w[0] - '0')
		c.w = append(c.w, v)
		total += v
	}
	mn, mx := c.w[0], c.w[0]
	for _, v := range c.w {
		mn, mx = min(mn, v), max(mx, v)
	}
	if mn < 1 || mx > widthMax || total > totalMax {
		panic(bz.InvalidAt("widths", "widths の範囲が不正です", CodeBadWidths))
	}
	c.sep = ""
	if v, ok := sp["sep"]; ok {
		c.sep = v
	}
	found := false
	for _, s := range seps {
		if s == c.sep {
			found = true
		}
	}
	if !found {
		panic(bz.InvalidAt("sep", "sep が不正です", CodeBadSep))
	}
	c.pad = int(bz.SpecInt(sp, "pad", 0, 1, 0))
	ch := "digit"
	if v, ok := sp["chars"]; ok {
		ch = v
	}
	if ch != "digit" && ch != "alnum" {
		panic(bz.InvalidAt("chars", "chars は digit か alnum です", CodeBadChars))
	}
	c.alnum = ch == "alnum"
	c.K = len(c.w)
	return c
}

func okSeg(s string, w int, c *cfg) bool {
	rs := []rune(s)
	if len(rs) != w {
		return false
	}
	for _, ch := range rs {
		if c.alnum {
			if !strings.ContainsRune(alnumChars, ch) {
				return false
			}
		} else if !(ch >= '0' && ch <= '9') {
			return false
		}
	}
	return true
}

func zeros(w int) string { return strings.Repeat("0", w) }

// parseCode はコード → 段ごとの文字列のリスト。誤りは !INVALID。
func parseCode(code string, c *cfg) []string {
	if code == "" {
		panic(bz.Invalid("コードが空です", CodeCodeEmpty))
	}
	var parts []string
	if c.sep != "" {
		parts = strings.Split(code, c.sep)
	} else {
		rs := []rune(code)
		n := len(rs)
		tot := 0
		cuts := make([]int, 0, len(c.w))
		for _, w := range c.w {
			tot += w
			cuts = append(cuts, tot)
		}
		var L int
		if c.pad == 1 {
			if n != tot {
				panic(bz.Invalid("コードの長さが不正です", CodeBadCodeLength))
			}
			L = c.K
		} else {
			L = 0
			for i, cu := range cuts {
				if cu == n {
					L = i + 1
					break
				}
			}
			if L == 0 {
				panic(bz.Invalid("コードの長さが不正です", CodeBadCodeLength))
			}
		}
		pos := 0
		for i := 0; i < L; i++ {
			parts = append(parts, string(rs[pos:pos+c.w[i]]))
			pos += c.w[i]
		}
	}
	if c.pad == 1 {
		if len(parts) != c.K {
			panic(bz.Invalid("段の数が不正です", CodeBadLevelCount))
		}
	} else if len(parts) > c.K {
		panic(bz.Invalid("段の数が不正です", CodeBadLevelCount))
	}
	for i, s := range parts {
		if !okSeg(s, c.w[i], c) {
			panic(bz.Invalid("段の書き方が不正です", CodeBadSegment))
		}
	}
	segs := append([]string(nil), parts...)
	if c.pad == 1 {
		for len(segs) > 0 && segs[len(segs)-1] == zeros(c.w[len(segs)-1]) {
			segs = segs[:len(segs)-1]
		}
	}
	if len(segs) == 0 {
		panic(bz.Invalid("コードが全部 0 です", CodeZeroSegment))
	}
	for i, s := range segs {
		if s == zeros(c.w[i]) {
			panic(bz.Invalid("段が 0 です", CodeZeroSegment))
		}
	}
	return segs
}

func fmtCode(segs []string, c *cfg) string {
	parts := append([]string(nil), segs...)
	if c.pad == 1 {
		for i := len(parts); i < c.K; i++ {
			parts = append(parts, zeros(c.w[i]))
		}
	}
	return strings.Join(parts, c.sep)
}

func segVal(s string, c *cfg) int64 {
	var v int64
	for _, ch := range s {
		d := int64(strings.IndexRune(alnumChars, ch))
		if c.alnum {
			v = v*36 + d
		} else {
			v = v*10 + d
		}
	}
	return v
}

func segStr(v int64, w int, c *cfg) string {
	if v < 1 {
		panic(bz.Invalid("段の番号は 1 以上です", CodeBadSegment))
	}
	var s string
	if c.alnum {
		var digs []byte
		for x := v; x > 0; x /= 36 {
			digs = append(digs, alnumChars[x%36])
		}
		for i, j := 0, len(digs)-1; i < j; i, j = i+1, j-1 {
			digs[i], digs[j] = digs[j], digs[i]
		}
		s = string(digs)
	} else {
		s = strconv.FormatInt(v, 10)
	}
	if len(s) > w {
		panic(bz.RangeErr("段の桁数に入りません", CodeSegmentOverflow))
	}
	return strings.Repeat("0", w-len(s)) + s
}

// Validate はコードが定義どおりか。コードの書き方の誤りは false（spec の誤りは !INVALID@名前）。
func Validate(code, spec string) (res bool, err error) {
	res, err = validateRaw(code, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeValidate, code, spec)
	}
	return
}

// validateRaw は Validate の本体（エラーの文に「見る引数」を付ける前）。
func validateRaw(code, spec string) (res bool, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	// parseCode が投げる誤りは場所なしの !INVALID だけ。
	return bz.Try(func() { parseCode(code, c) }) == nil, nil
}

// Level はコードの段数。
func Level(code, spec string) (res int, err error) {
	res, err = levelRaw(code, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeLevel, code, spec)
	}
	return
}

// levelRaw は Level の本体（エラーの文に「見る引数」を付ける前）。
func levelRaw(code, spec string) (res int, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	return len(parseCode(code, c)), nil
}

// Segments はコードを段ごとに分けたもの。
func Segments(code, spec string) (res []string, err error) {
	res, err = segmentsRaw(code, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeSegments, code, spec)
	}
	return
}

// segmentsRaw は Segments の本体（エラーの文に「見る引数」を付ける前）。
func segmentsRaw(code, spec string) (res []string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	return parseCode(code, c), nil
}

// Join は段ごとの文字列からコードを組み立てる。
func Join(segments []string, spec string) (res string, err error) {
	res, err = joinRaw(segments, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeJoin, segments, spec)
	}
	return
}

// joinRaw は Join の本体（エラーの文に「見る引数」を付ける前）。
func joinRaw(segments []string, spec string) (res string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	bz.NeedList(len(segments), bz.NMax)
	if len(segments) == 0 || len(segments) > c.K {
		panic(bz.Invalid("段の数が不正です", CodeBadLevelCount))
	}
	for i, s := range segments {
		if !okSeg(s, c.w[i], c) || s == zeros(c.w[i]) {
			panic(bz.Invalid("段の書き方が不正です", CodeBadSegment))
		}
	}
	return fmtCode(segments, c), nil
}

// Parent は親のコード。最上位なら (空文字, false, nil)。
func Parent(code, spec string) (res string, ok bool, err error) {
	res, ok, err = parentRaw(code, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeParent, code, spec)
	}
	return
}

// parentRaw は Parent の本体（エラーの文に「見る引数」を付ける前）。
func parentRaw(code, spec string) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	segs := parseCode(code, c)
	if len(segs) == 1 {
		return "", false, nil
	}
	return fmtCode(segs[:len(segs)-1], c), true, nil
}

// Ancestors は祖先のコード（親から最上位へ）。
func Ancestors(code, spec string) (res []string, err error) {
	res, err = ancestorsRaw(code, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeAncestors, code, spec)
	}
	return
}

// ancestorsRaw は Ancestors の本体（エラーの文に「見る引数」を付ける前）。
func ancestorsRaw(code, spec string) (res []string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	segs := parseCode(code, c)
	out := []string{}
	for k := len(segs) - 1; k >= 1; k-- {
		out = append(out, fmtCode(segs[:k], c))
	}
	return out, nil
}

// IsAncestor は a が b の祖先か。
func IsAncestor(a, b, spec string) (res bool, err error) {
	res, err = isAncestorRaw(a, b, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeIsAncestor, a, b, spec)
	}
	return
}

// isAncestorRaw は IsAncestor の本体（エラーの文に「見る引数」を付ける前）。
func isAncestorRaw(a, b, spec string) (res bool, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	sa, sb := parseCode(a, c), parseCode(b, c)
	if len(sa) >= len(sb) {
		return false, nil
	}
	for i := range sa {
		if sa[i] != sb[i] {
			return false, nil
		}
	}
	return true, nil
}

func lessSegs(a, b []string) bool {
	for i := 0; i < len(a) && i < len(b); i++ {
		if a[i] != b[i] {
			return a[i] < b[i]
		}
	}
	return len(a) < len(b)
}

// Sort はコードを階層の順（親が先・同じ段は昇順）に並べる。
func Sort(codes []string, spec string) (res []string, err error) {
	res, err = sortRaw(codes, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeSort, codes, spec)
	}
	return
}

// sortRaw は Sort の本体（エラーの文に「見る引数」を付ける前）。
func sortRaw(codes []string, spec string) (res []string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	bz.NeedList(len(codes), bz.NMax)
	type keyed struct {
		segs []string
		i    int
		x    string
	}
	ks := make([]keyed, len(codes))
	for i, x := range codes {
		ks[i] = keyed{parseCode(x, c), i, x}
	}
	sort.SliceStable(ks, func(a, b int) bool { return lessSegs(ks[a].segs, ks[b].segs) })
	out := make([]string, len(ks))
	for i, k := range ks {
		out[i] = k.x
	}
	return out, nil
}

// ToTable はコードの一覧を 子|親 の表にする。
func ToTable(codes []string, spec string) (res [][]string, err error) {
	res, err = toTableRaw(codes, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeToTable, codes, spec)
	}
	return
}

// toTableRaw は ToTable の本体（エラーの文に「見る引数」を付ける前）。
func toTableRaw(codes []string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	bz.NeedList(len(codes), bz.NMax)
	out := [][]string{}
	for _, x := range codes {
		segs := parseCode(x, c)
		p := ""
		if len(segs) > 1 {
			p = fmtCode(segs[:len(segs)-1], c)
		}
		out = append(out, []string{x, p})
	}
	return out, nil
}

// FromTable は親子の表（子|親|…）から、兄弟の順にコードを振る。結果は id|コード の行。
func FromTable(table [][]string, spec string) (res [][]string, err error) {
	res, err = fromTableRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookCodeFromTable, table, spec)
	}
	return
}

// fromTableRaw は FromTable の本体（エラーの文に「見る引数」を付ける前）。
func fromTableRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	bz.NeedRows(len(table), bz.NMax)
	t := tree.Load(table, false)
	type frame struct {
		k     string
		no    int
		psegs []string
	}
	out := [][]string{}
	var stack []frame
	for i := len(t.Roots) - 1; i >= 0; i-- {
		stack = append(stack, frame{t.Roots[i], i + 1, nil})
	}
	for len(stack) > 0 {
		f := stack[len(stack)-1]
		stack = stack[:len(stack)-1]
		L := len(f.psegs) + 1
		if L > c.K {
			panic(bz.RangeErr("段の数が多すぎます", CodeTooManyLevels))
		}
		segs := append(append([]string(nil), f.psegs...), segStr(int64(f.no), c.w[L-1], c))
		out = append(out, []string{f.k, fmtCode(segs, c)})
		ch := t.Kids[f.k]
		for i := len(ch) - 1; i >= 0; i-- {
			stack = append(stack, frame{ch[i], i + 1, segs})
		}
	}
	return out, nil
}

// NextSibling は parent（空なら最上位）の下の次の兄弟のコード（fill 0 は最大の次・1 は空いている最小）。
func NextSibling(codes []string, parent, spec string, fill int) (res string, err error) {
	res, err = nextSiblingRaw(codes, parent, spec, fill)
	if err != nil {
		err = comcodes.Look(err, lookCodeNextSibling, codes, parent, spec, fill)
	}
	return
}

// nextSiblingRaw は NextSibling の本体（エラーの文に「見る引数」を付ける前）。
func nextSiblingRaw(codes []string, parent, spec string, fill int) (res string, err error) {
	defer bz.Catch(&err)
	c := newCfg(spec)
	if fill < 0 || fill > 1 {
		panic(bz.Invalid("fill は 0 か 1 です", comcodes.CodeBadEnum))
	}
	bz.NeedList(len(codes), bz.NMax)
	cs := make([][]string, len(codes))
	for i, x := range codes {
		cs[i] = parseCode(x, c)
	}
	var psegs []string
	if parent != "" {
		psegs = parseCode(parent, c)
	}
	L := len(psegs) + 1
	if L > c.K {
		panic(bz.RangeErr("段の数が多すぎます", CodeTooManyLevels))
	}
	used := map[int64]bool{}
	var mx int64
	for _, s := range cs {
		if len(s) != L {
			continue
		}
		same := true
		for i := 0; i < L-1; i++ {
			if s[i] != psegs[i] {
				same = false
			}
		}
		if same {
			v := segVal(s[len(s)-1], c)
			used[v] = true
			mx = max(mx, v)
		}
	}
	var v int64
	if fill == 0 {
		v = mx + 1
	} else {
		v = 1
		for used[v] {
			v++
		}
	}
	return fmtCode(append(append([]string(nil), psegs...), segStr(v, c.w[L-1], c)), c), nil
}
