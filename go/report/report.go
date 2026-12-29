package report

import (
	"math/big"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	keyMax     = 8
	perPageMax = 1000
)

func digits(s string) bool { return bz.IsASCIIDigits(s) }

// specNames は spec の名前を書いた順に（spec は ParseSpec で確かめ済み）。
func specNames(spec string) []string {
	var out []string
	for _, p := range strings.Split(spec, ";") {
		if p == "" {
			continue
		}
		name, _, _ := strings.Cut(p, "=") // ParseSpec が「名前=値」の形を確かめ済み
		out = append(out, name)
	}
	return out
}

// cols は 1,2,3（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what。
func cols(s, what string) []int {
	out := []int{}
	if s == "" {
		return out
	}
	for _, p := range strings.Split(s, ",") {
		if !digits(p) || len(p) > 4 {
			panic(bz.InvalidAt(what, "列番号が不正です", CodeBadColumnList))
		}
		v, _ := strconv.Atoi(p)
		if v < 1 {
			panic(bz.InvalidAt(what, "列番号が不正です", CodeBadColumnList))
		}
		for _, x := range out {
			if x == v {
				panic(bz.InvalidAt(what, "列番号が重複しています", CodeBadColumnList))
			}
		}
		out = append(out, v)
	}
	return out
}

// rect は全部の行の列数が同じであること（列数を返す）。
func rect(rows [][]string) int {
	if len(rows) == 0 {
		return 0
	}
	w := len(rows[0])
	for _, r := range rows {
		if len(r) != w {
			panic(bz.Invalid("行の列数がそろっていません", CodeRaggedRows))
		}
	}
	if w < 1 {
		panic(bz.Invalid("列がありません", CodeNoColumns))
	}
	return w
}

// levels は各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。
func levels(rows [][]string, keys []int) []int {
	out := make([]int, len(rows))
	for i, r := range rows {
		lv := 0
		if i > 0 {
			for j, k := range keys {
				if r[k-1] != rows[i-1][k-1] {
					lv = j + 1
					break
				}
			}
		}
		out[i] = lv
	}
	return out
}

var (
	breakKnown = append([]string{"keys", "sum", "grand", "labelcol", "single", "detail", "g"}, func() []string {
		var o []string
		for i := 1; i <= keyMax; i++ {
			o = append(o, "s"+strconv.Itoa(i))
		}
		return o
	}()...)
	runKnown   = []string{"keys", "sum"}
	pageKnown  = []string{"head", "keep", "newpage"}
	blankKnown = []string{"cols", "mode", "starts"}
)

func specStr(sp bz.Spec, name, def string) string {
	if v, ok := sp[name]; ok {
		return v
	}
	return def
}

func inSet(xs []int, v int) bool {
	for _, x := range xs {
		if x == v {
			return true
		}
	}
	return false
}

// parseCol は表の c 列目（1 始まり）を小数として読み、共通の桁数にそろえる。
func parseCol(rows [][]string, c int) ([]int64, int) {
	ms := make([]int64, len(rows))
	scs := make([]int, len(rows))
	S := 0
	for i, r := range rows {
		ms[i], scs[i] = bz.ParseDec(r[c-1])
		if scs[i] > S {
			S = scs[i]
		}
	}
	xs := make([]int64, len(rows))
	for i := range rows {
		xs[i] = bz.Rescale(ms[i], scs[i], S)
	}
	return xs, S
}

// InsertTotals はキーが変わる所に小計・合計の行を入れる。結果の各行は 種類（D・S1〜S8・G）に表の列を続けたもの。
func InsertTotals(table [][]string, spec string) (res [][]string, err error) {
	res, err = insertTotalsRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookBreakInsertTotals, table, spec)
	}
	return
}

// insertTotalsRaw は InsertTotals の本体（エラーの文に「見る引数」を付ける前）。
func insertTotalsRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, breakKnown, nil)
	keys := cols(specStr(sp, "keys", ""), "keys")
	sums := cols(specStr(sp, "sum", ""), "sum")
	grand := bz.SpecInt(sp, "grand", 0, 1, 1)
	single := bz.SpecInt(sp, "single", 0, 1, 1)
	detail := bz.SpecInt(sp, "detail", 0, 1, 1)
	labelcol := 0
	if lc, ok := sp["labelcol"]; ok {
		lcs := cols(lc, "labelcol")
		if len(lcs) != 1 {
			panic(bz.InvalidAt("labelcol", "labelcol は列 1 つです", CodeBadLabelColumn))
		}
		labelcol = lcs[0]
	}
	if len(keys) > keyMax {
		panic(bz.InvalidAt("keys", "キーは 8 つまでです", CodeTooManyKeys))
	}
	for _, k := range keys {
		if inSet(sums, k) {
			panic(bz.InvalidAt("sum", "キーの列は合計できません", CodeSumKeyOverlap))
		}
	}
	if labelcol != 0 && (inSet(keys, labelcol) || inSet(sums, labelcol)) {
		panic(bz.InvalidAt("labelcol", "見出しの列がキー・合計の列と重なっています", CodeBadLabelColumn))
	}
	nKeys := len(keys)
	labels := map[int]string{}
	for j := 1; j <= nKeys; j++ {
		labels[j] = specStr(sp, "s"+strconv.Itoa(j), "小計")
	}
	glabel := specStr(sp, "g", "合計")
	for _, name := range specNames(spec) {
		if strings.HasPrefix(name, "s") && digits(name[1:]) && (len(name[1:]) > 18 || mustInt(name[1:]) > nKeys) {
			panic(bz.InvalidAt(name, "キーの数より大きい段の見出しです", CodeBadLevelLabel))
		}
	}
	w := rect(rows)
	chk := append(append([]int(nil), keys...), sums...)
	if labelcol != 0 {
		chk = append(chk, labelcol)
	}
	for _, c := range chk {
		if c > w {
			panic(bz.Invalid("列番号が列数を超えています", CodeColumnOutOfTable))
		}
	}
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	// 合計する列ごとの桁数
	sc := map[int]int{}
	xs := map[int][]int64{}
	for _, c := range sums {
		xs[c], sc[c] = parseCol(rows, c)
	}
	lv := levels(rows, keys)
	n := len(rows)
	out := [][]string{}
	// 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい（出力する小計・合計だけ答えとして確かめる）
	acc := make([]map[int]*big.Int, nKeys+1)
	newAcc := func() map[int]*big.Int {
		m := map[int]*big.Int{}
		for _, c := range sums {
			m[c] = new(big.Int)
		}
		return m
	}
	for i := range acc {
		acc[i] = newAcc()
	}
	cnt := make([]int, nKeys+1)

	totalRow := func(level, iLast int) []string {
		row := make([]string, w)
		for j := 0; j < level; j++ {
			row[keys[j]-1] = rows[iLast][keys[j]-1]
		}
		for _, c := range sums {
			row[c-1] = bz.FmtAnsBig(acc[level][c], sc[c])
		}
		if labelcol != 0 {
			if level >= 1 {
				row[labelcol-1] = labels[level]
			} else {
				row[labelcol-1] = glabel
			}
		}
		kind := "G"
		if level >= 1 {
			kind = "S" + strconv.Itoa(level)
		}
		return append([]string{kind}, row...)
	}
	closeFrom := func(levelFrom, iLast int) {
		for lev := nKeys; lev >= levelFrom; lev-- {
			if cnt[lev] >= 2 || single == 1 {
				out = append(out, totalRow(lev, iLast))
			}
			acc[lev] = newAcc()
			cnt[lev] = 0
		}
	}
	for i := 0; i < n; i++ {
		if i > 0 && lv[i] > 0 {
			closeFrom(lv[i], i-1)
		}
		if detail == 1 {
			out = append(out, append([]string{"D"}, rows[i]...))
		}
		for lev := 0; lev <= nKeys; lev++ {
			for _, c := range sums {
				acc[lev][c].Add(acc[lev][c], big.NewInt(xs[c][i]))
			}
			cnt[lev]++
		}
	}
	closeFrom(1, n-1)
	if grand == 1 {
		out = append(out, totalRow(0, n-1))
	}
	return out, nil
}

func mustInt(s string) int {
	v, _ := strconv.Atoi(s)
	return v
}

// BreakLevels は各行の「ここで切れる」段。
func BreakLevels(table [][]string, keys string) (res []int, err error) {
	res, err = breakLevelsRaw(table, keys)
	if err != nil {
		err = comcodes.Look(err, lookBreakBreakLevels, table, keys)
	}
	return
}

// breakLevelsRaw は BreakLevels の本体（エラーの文に「見る引数」を付ける前）。
func breakLevelsRaw(table [][]string, keys string) (res []int, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	ks := cols(keys, "keys")
	if len(ks) > keyMax {
		panic(bz.InvalidAt("keys", "キーは 8 つまでです", CodeTooManyKeys))
	}
	w := rect(rows)
	for _, k := range ks {
		if k > w {
			panic(bz.Invalid("列番号が列数を超えています", CodeColumnOutOfTable))
		}
	}
	return levels(rows, ks), nil
}

// RunningTotal はキーが変わるごとに 0 に戻る累計。
func RunningTotal(table [][]string, spec string) (res []string, err error) {
	res, err = runningTotalRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookBreakRunningTotal, table, spec)
	}
	return
}

// runningTotalRaw は RunningTotal の本体（エラーの文に「見る引数」を付ける前）。
func runningTotalRaw(table [][]string, spec string) (res []string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, runKnown, nil)
	keys := cols(specStr(sp, "keys", ""), "keys")
	scol := cols(specStr(sp, "sum", ""), "sum")
	if len(scol) != 1 {
		panic(bz.InvalidAt("sum", "sum は列 1 つです", CodeBadSumCount))
	}
	if len(keys) > keyMax {
		panic(bz.InvalidAt("keys", "キーは 8 つまでです", CodeTooManyKeys))
	}
	w := rect(rows)
	for _, k := range append(append([]int(nil), keys...), scol...) {
		if k > w {
			panic(bz.Invalid("列番号が列数を超えています", CodeColumnOutOfTable))
		}
	}
	xs, S := parseCol(rows, scol[0]) // rows が空なら w = 0 で、上の列番号の検査（1 以上）が先に誤りにする
	lv := levels(rows, keys)
	out := make([]string, 0, len(xs))
	t := new(big.Int)
	for i, x := range xs {
		if lv[i] > 0 {
			t = new(big.Int)
		}
		t.Add(t, big.NewInt(x))
		out = append(out, bz.FmtAnsBig(t, S))
	}
	return out, nil
}

func kindsOK(ks []string) []string {
	for _, k := range ks {
		if !(k == "D" || k == "G" || (len(k) == 2 && k[0] == 'S' && k[1] >= '1' && k[1] <= '8')) {
			panic(bz.Invalid("行の種類が不正です", CodeBadRowKind))
		}
	}
	return ks
}

func pageStarts(kinds []string, perPage int, sp bz.Spec) []int {
	head := int(bz.SpecInt(sp, "head", 0, perPageMax, 0))
	keep := bz.SpecInt(sp, "keep", 0, 1, 1)
	newpage := int(bz.SpecInt(sp, "newpage", 0, keyMax, 0))
	capN := perPage - head
	if capN < 1 {
		panic(bz.InvalidAt("head", "見出しの行数が 1 ページの行数以上です", CodeHeadTooLarge))
	}
	n := len(kinds)
	starts := []int{}
	if n == 0 {
		return starts
	}
	pageStart := 0
	starts = append(starts, 0)
	forced := false
	for i := 0; i < n; i++ {
		if i > pageStart {
			cnt := i - pageStart
			newp := false
			j := i
			if forced {
				newp = true
			} else if cnt >= capN {
				newp = true
				if keep == 1 && kinds[i] != "D" {
					t := i
					for t > pageStart+1 && kinds[t] != "D" {
						t--
					}
					if kinds[t] == "D" {
						j = t
					}
				}
			}
			if newp {
				starts = append(starts, j)
				pageStart = j
			}
		}
		k := kinds[i]
		forced = newpage > 0 && k[0] == 'S' && int(k[1]-'0') <= newpage
	}
	return starts
}

func perPageOK(v int) int {
	if v < 1 {
		panic(bz.Invalid("1 ページの行数は 1 以上です", CodePerPageTooSmall))
	}
	if v > perPageMax {
		panic(bz.RangeErr("1 ページの行数は 1000 までです", CodePerPageTooLarge))
	}
	return v
}

// PageBreaks は各ページの先頭の行（1 始まり）。
func PageBreaks(kinds []string, perPage int, spec string) (res []int, err error) {
	res, err = pageBreaksRaw(kinds, perPage, spec)
	if err != nil {
		err = comcodes.Look(err, lookPageBreaks, kinds, perPage, spec)
	}
	return
}

// pageBreaksRaw は PageBreaks の本体（エラーの文に「見る引数」を付ける前）。
func pageBreaksRaw(kinds []string, perPage int, spec string) (res []int, err error) {
	defer bz.Catch(&err)
	bz.NeedList(len(kinds), bz.NMax)
	ks := kindsOK(kinds)
	pp := perPageOK(perPage)
	sp := bz.ParseSpec(spec, pageKnown, nil)
	out := []int{}
	for _, s := range pageStarts(ks, pp, sp) {
		out = append(out, s+1)
	}
	return out, nil
}

// PageNumbers は各行のページ番号。
func PageNumbers(kinds []string, perPage int, spec string) (res []int, err error) {
	res, err = pageNumbersRaw(kinds, perPage, spec)
	if err != nil {
		err = comcodes.Look(err, lookPageNumbers, kinds, perPage, spec)
	}
	return
}

// pageNumbersRaw は PageNumbers の本体（エラーの文に「見る引数」を付ける前）。
func pageNumbersRaw(kinds []string, perPage int, spec string) (res []int, err error) {
	defer bz.Catch(&err)
	bz.NeedList(len(kinds), bz.NMax)
	ks := kindsOK(kinds)
	pp := perPageOK(perPage)
	sp := bz.ParseSpec(spec, pageKnown, nil)
	starts := pageStarts(ks, pp, sp)
	out := []int{}
	pg, nxt := 0, 0
	for i := range ks {
		for nxt < len(starts) && starts[nxt] <= i {
			pg++
			nxt++
		}
		out = append(out, pg)
	}
	return out, nil
}

// PageCarry はページごとの前ページ繰越・当ページ計・次ページ繰越。結果は ページ|繰越|計|次への繰越 の行。
func PageCarry(amounts []string, pages []int64) (res [][]string, err error) {
	res, err = pageCarryRaw(amounts, pages)
	if err != nil {
		err = comcodes.Look(err, lookPageCarry, amounts, pages)
	}
	return
}

// pageCarryRaw は PageCarry の本体（エラーの文に「見る引数」を付ける前）。
func pageCarryRaw(amounts []string, pages []int64) (res [][]string, err error) {
	defer bz.Catch(&err)
	bz.NeedList(len(amounts), bz.NMax)
	bz.NeedList(len(pages), bz.NMax)
	if len(amounts) != len(pages) {
		panic(bz.Invalid("件数が違います", CodeCountMismatch))
	}
	if len(pages) == 0 {
		return [][]string{}, nil
	}
	ok := pages[0] == 1
	for i := 1; ok && i < len(pages); i++ {
		if d := pages[i] - pages[i-1]; d != 0 && d != 1 {
			ok = false
		}
	}
	if !ok {
		panic(bz.Invalid("ページ番号は 1 から 0 か 1 ずつ増えます", CodeBadPageNumbers))
	}
	ms := make([]int64, len(amounts))
	scs := make([]int, len(amounts))
	has := make([]bool, len(amounts))
	S := 0
	for i, a := range amounts {
		if a != "" {
			ms[i], scs[i] = bz.ParseDec(a)
			has[i] = true
			if scs[i] > S {
				S = scs[i]
			}
		}
	}
	npage := int(pages[len(pages)-1])
	tot := make([]*big.Int, npage+1)
	for i := range tot {
		tot[i] = new(big.Int)
	}
	for i, p := range pages {
		var x int64
		if has[i] {
			x = bz.Rescale(ms[i], scs[i], S)
		}
		tot[p].Add(tot[p], big.NewInt(x))
	}
	out := [][]string{}
	cin := new(big.Int)
	for p := 1; p <= npage; p++ {
		cout := new(big.Int).Add(cin, tot[p])
		out = append(out, []string{strconv.Itoa(p), bz.FmtAnsBig(cin, S), bz.FmtAnsBig(tot[p], S), bz.FmtAnsBig(cout, S)})
		cin = cout
	}
	return out, nil
}

func cpWidth(ch rune) int {
	if ch < 0x20 || ch == 0x7F {
		panic(bz.Invalid("制御文字は幅を決められません", CodeControlChar))
	}
	if (ch >= 0x20 && ch <= 0x7E) || (ch >= 0xFF61 && ch <= 0xFF9F) {
		return 1
	}
	return 2
}

func width(s string) int {
	t := 0
	for _, c := range s {
		t += cpWidth(c)
	}
	return t
}

const fwDigit = "０１２３４５６７８９"

// code は理由の番号（省略なら列挙の番号の誤り com.BAD_ENUM）。
func needRange(v, lo, hi int, code ...string) int {
	c := comcodes.CodeBadEnum
	if len(code) > 0 {
		c = code[0]
	}
	if v < lo || v > hi {
		panic(bz.Invalid("範囲の外です", c))
	}
	return v
}

// BlankRepeats は同じ値が続くときの表示を省く（cols の列。mode 0 は左の列が全部同じとき・1 は列ごと。starts の行は省かない）。
func BlankRepeats(table [][]string, spec string) (res [][]string, err error) {
	res, err = blankRepeatsRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookFormatBlankRepeats, table, spec)
	}
	return
}

// blankRepeatsRaw は BlankRepeats の本体（エラーの文に「見る引数」を付ける前）。
func blankRepeatsRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, blankKnown, nil)
	cs := cols(specStr(sp, "cols", ""), "cols")
	mode := bz.SpecInt(sp, "mode", 0, 1, 0)
	st := cols(specStr(sp, "starts", ""), "starts")
	w := rect(rows)
	for _, c := range cs {
		if c > w {
			panic(bz.Invalid("列番号が列数を超えています", CodeColumnOutOfTable))
		}
	}
	out := [][]string{}
	for i, r := range rows {
		row := append([]string(nil), r...)
		if i > 0 && !inSet(st, i+1) {
			prev := rows[i-1]
			same := true
			for _, c := range cs {
				eq := r[c-1] == prev[c-1]
				if mode == 0 {
					same = same && eq
					if same {
						row[c-1] = ""
					}
				} else if eq {
					row[c-1] = ""
				}
			}
		}
		out = append(out, row)
	}
	return out, nil
}

// DisplayWidth は表示の幅（半角 1・全角 2・半角カナ 1）。制御文字は !INVALID。
func DisplayWidth(text string) (res int, err error) {
	res, err = displayWidthRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookFormatDisplayWidth, text)
	}
	return
}

// displayWidthRaw は DisplayWidth の本体（エラーの文に「見る引数」を付ける前）。
func displayWidthRaw(text string) (res int, err error) {
	defer bz.Catch(&err)
	return width(text), nil
}

// Fit は text を幅 w に整える（align 0 左・1 右・2 中央。overflow 0 は入らなければ !RANGE・1 は切る）。
func Fit(text string, w, align, overflow int) (res string, err error) {
	res, err = fitRaw(text, w, align, overflow)
	if err != nil {
		err = comcodes.Look(err, lookFormatFit, text, w, align, overflow)
	}
	return
}

// fitRaw は Fit の本体（エラーの文に「見る引数」を付ける前）。
func fitRaw(text string, w, align, overflow int) (res string, err error) {
	defer bz.Catch(&err)
	wd := needRange(w, 0, 1000, CodeBadWidth)
	al := needRange(align, 0, 2)
	ov := needRange(overflow, 0, 1)
	tw := width(text)
	if tw > wd {
		if ov == 0 {
			panic(bz.RangeErr("幅に入りません", CodeTextTooWide))
		}
		var cut []rune
		acc := 0
		for _, ch := range text {
			cw := cpWidth(ch)
			if acc+cw > wd {
				break
			}
			cut = append(cut, ch)
			acc += cw
		}
		text, tw = string(cut), acc
	}
	extra := wd - tw
	switch al {
	case 0:
		return text + strings.Repeat(" ", extra), nil
	case 1:
		return strings.Repeat(" ", extra) + text, nil
	}
	left := extra / 2
	return strings.Repeat(" ", left) + text + strings.Repeat(" ", extra-left), nil
}

// Amount は金額の表示（width 桁にそろえる。negStyle 0 -・1 ▲・2 △・3 ()・4 後ろの -。comma は 3 桁区切り・fullwidth は全角）。
func Amount(value string, w, negStyle int, comma, fullwidth bool) (res string, err error) {
	res, err = amountRaw(value, w, negStyle, comma, fullwidth)
	if err != nil {
		err = comcodes.Look(err, lookFormatAmount, value, w, negStyle, comma, fullwidth)
	}
	return
}

// amountRaw は Amount の本体（エラーの文に「見る引数」を付ける前）。
func amountRaw(value string, w, negStyle int, comma, fullwidth bool) (res string, err error) {
	defer bz.Catch(&err)
	m, sc := bz.ParseDec(value)
	wd := needRange(w, 0, 1000, CodeBadWidth)
	ns := needRange(negStyle, 0, 4)
	neg := m < 0
	if neg {
		m = -m
	}
	body := bz.FmtDec(m, sc)
	ip, fp := body, ""
	if i := strings.IndexByte(body, '.'); i >= 0 {
		ip, fp = body[:i], body[i+1:]
	}
	if comma {
		var g []string
		for len(ip) > 3 {
			g = append(g, ip[len(ip)-3:])
			ip = ip[:len(ip)-3]
		}
		g = append(g, ip)
		for i, j := 0, len(g)-1; i < j; i, j = i+1, j-1 {
			g[i], g[j] = g[j], g[i]
		}
		ip = strings.Join(g, ",")
	}
	s := ip
	if fp != "" {
		s += "." + fp
	}
	if fullwidth {
		var rs []rune
		fd := []rune(fwDigit)
		for _, ch := range s {
			switch ch {
			case ',':
				rs = append(rs, '，')
			case '.':
				rs = append(rs, '．')
			default:
				rs = append(rs, fd[ch-'0'])
			}
		}
		s = string(rs)
	}
	if neg {
		switch ns {
		case 0:
			if fullwidth {
				s = "－" + s
			} else {
				s = "-" + s
			}
		case 1:
			s = "▲" + s
		case 2:
			s = "△" + s
		case 3:
			if fullwidth {
				s = "（" + s + "）"
			} else {
				s = "(" + s + ")"
			}
		default:
			if fullwidth {
				s += "－"
			} else {
				s += "-"
			}
		}
	}
	tw := width(s)
	if tw > wd && wd > 0 {
		panic(bz.RangeErr("幅に入りません", CodeTextTooWide))
	}
	pad := " "
	if fullwidth {
		pad = "　"
	}
	if wd > 0 {
		div := 1
		if fullwidth {
			div = 2
		}
		k := (wd - tw) / div
		s = strings.Repeat(pad, k) + s
		if (wd-tw)%div != 0 {
			s = " " + s
		}
	}
	return s, nil
}
