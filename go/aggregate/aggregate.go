package aggregate

import (
	"fmt"
	"math/big"
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	cal "mileage-techno.com/hikarikit/dates_calc"
	terms "mileage-techno.com/hikarikit/dates_terms"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	spanMax = 36600 // 期間の一覧・欠けた期間の補いで数える日数の上限
	ageMax  = 200
	histMax = 10000
)

// pdate は YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID。
func pdate(s string) int {
	if len(s) != 10 || s[4] != '-' || s[7] != '-' || !cal.IsDig(s[:4]) || !cal.IsDig(s[5:7]) || !cal.IsDig(s[8:]) {
		panic(bz.Invalid("日付の形が不正です", cal.CodeDateFormat))
	}
	y, m, d := cal.Atoi(s[:4]), cal.Atoi(s[5:7]), cal.Atoi(s[8:])
	if y < 1 || m < 1 || m > 12 || d < 1 || d > cal.Dim(y, m) {
		panic(bz.Invalid("存在しない日付です", comcodes.CodeNoSuchDate))
	}
	return cal.ToOrd(y, m, d)
}

func colDec(rows [][]string, c int) ([]int64, int) {
	ms := make([]int64, len(rows))
	scs := make([]int, len(rows))
	for i, r := range rows {
		if len(r) <= c {
			panic(bz.Invalid("行の列が足りません", CodeRowTooShort))
		}
		ms[i], scs[i] = bz.ParseDec(r[c])
	}
	if len(rows) == 0 {
		return []int64{}, 0
	}
	S := 0
	for _, sc := range scs {
		if sc > S {
			S = sc
		}
	}
	out := make([]int64, len(rows))
	for i := range ms {
		out[i] = bz.Rescale(ms[i], scs[i], S)
	}
	return out, S
}

var periodKnown = []string{"start", "closing", "naming", "fill"}

// periodArgs は指定を読む。start は単位 3〜5、closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
func periodArgs(spec string, unit int) (start, closing, naming, fill int) {
	sp := bz.ParseSpec(spec, periodKnown, nil)
	if (unit == 3 || unit == 4 || unit == 5) && !sp.Has("start") {
		panic(bz.InvalidAt("start", "start が必要です", bizcore.CodeSpecMissingName))
	}
	if unit == 7 && !sp.Has("closing") {
		panic(bz.InvalidAt("closing", "closing が必要です", bizcore.CodeSpecMissingName))
	}
	start = int(bz.SpecInt(sp, "start", 1, 12, 4))
	closing = int(bz.SpecInt(sp, "closing", 0, 31, 31))
	naming = int(bz.SpecInt(sp, "naming", 0, 1, 0))
	if unit == 7 && naming == 1 && closing > 28 {
		panic(bz.InvalidAt("naming", "naming=1 の締め日は 0〜28 です", CodeBadNamingClosing))
	}
	fill = int(bz.SpecInt(sp, "fill", 0, 1, 0))
	return
}

func needUnit(unit int) int {
	if unit < 0 || unit > 7 {
		panic(bz.Invalid("単位は 0〜7 です", comcodes.CodeBadEnum))
	}
	return unit
}

func periodLabel(n, unit, start, closing, naming int) string {
	d := bz.Must(cal.DateOf(n))
	y, m, _ := cal.FromOrd(n)
	switch unit {
	case 0:
		return cal.FmtDate(n)
	case 1:
		return fmt.Sprintf("%04d-W%02d", bz.Must(cal.ISOWeekYear(d)), bz.Must(cal.ISOWeek(d)))
	case 2:
		return fmt.Sprintf("%04d-%02d", y, m)
	case 3:
		return fmt.Sprintf("%04d-Q%d", bz.Must(cal.FiscalYear(d, start)), bz.Must(cal.FiscalQuarter(d, start)))
	case 4:
		return fmt.Sprintf("%04d-H%d", bz.Must(cal.FiscalYear(d, start)), bz.Must(cal.FiscalHalf(d, start)))
	case 5:
		return fmt.Sprintf("%04d", bz.Must(cal.FiscalYear(d, start)))
	case 6:
		return fmt.Sprintf("%04d", y)
	}
	return bz.Must(terms.TermsFiscalMonth(d, closing, naming))
}

func allLabels(n1, n2, unit, start, closing, naming int) []string {
	if n2-n1 > spanMax {
		panic(bz.RangeErr("期間が長すぎます", CodePeriodTooLong))
	}
	seen := map[string]bool{}
	for n := n1; n <= n2; n++ {
		seen[periodLabel(n, unit, start, closing, naming)] = true
	}
	out := make([]string, 0, len(seen))
	for k := range seen {
		out = append(out, k)
	}
	sort.Strings(out)
	return out
}

// PeriodOf は日付の期間の名前（unit 0 日・1 ISO 週・2 月・3 四半期・4 半期・5 年度・6 年・7 月度）。
func PeriodOf(date string, unit int, spec string) (res string, err error) {
	res, err = periodOfRaw(date, unit, spec)
	if err != nil {
		err = comcodes.Look(err, lookPeriodPeriodOf, date, unit, spec)
	}
	return
}

// periodOfRaw は PeriodOf の本体（エラーの文に「見る引数」を付ける前）。
func periodOfRaw(date string, unit int, spec string) (res string, err error) {
	defer bz.Catch(&err)
	n := pdate(date)
	u := needUnit(unit)
	start, closing, naming, _ := periodArgs(spec, u)
	return periodLabel(n, u, start, closing, naming), nil
}

// ListPeriods は期間 from〜to の期間の名前の一覧（昇順）。
func ListPeriods(from, to string, unit int, spec string) (res []string, err error) {
	res, err = listPeriodsRaw(from, to, unit, spec)
	if err != nil {
		err = comcodes.Look(err, lookPeriodListPeriods, from, to, unit, spec)
	}
	return
}

// listPeriodsRaw は ListPeriods の本体（エラーの文に「見る引数」を付ける前）。
func listPeriodsRaw(from, to string, unit int, spec string) (res []string, err error) {
	defer bz.Catch(&err)
	a, b := pdate(from), pdate(to)
	u := needUnit(unit)
	start, closing, naming, _ := periodArgs(spec, u)
	if a > b {
		panic(bz.Invalid("開始が終了より後です", cal.CodePeriodReversed))
	}
	return allLabels(a, b, u, start, closing, naming), nil
}

// ByPeriod は表（日付|金額）の期間ごとの件数と合計。結果は 期間|件数|合計 の行。
func ByPeriod(table [][]string, unit int, spec string) (res [][]string, err error) {
	res, err = byPeriodRaw(table, unit, spec)
	if err != nil {
		err = comcodes.Look(err, lookPeriodByPeriod, table, unit, spec)
	}
	return
}

// byPeriodRaw は ByPeriod の本体（エラーの文に「見る引数」を付ける前）。
func byPeriodRaw(table [][]string, unit int, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	u := needUnit(unit)
	start, closing, naming, fill := periodArgs(spec, u)
	dates := make([]int, len(rows))
	for i, r := range rows {
		if len(r) < 2 {
			panic(bz.Invalid("行の列が足りません", CodeRowTooShort))
		}
		dates[i] = pdate(r[0])
	}
	xs, S := colDec(rows, 1)
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	type acc struct {
		c int
		t *big.Int
	}
	agg := map[string]*acc{}
	for i, d := range dates {
		lab := periodLabel(d, u, start, closing, naming)
		a, ok := agg[lab]
		if !ok {
			a = &acc{0, new(big.Int)}
			agg[lab] = a
		}
		a.c++
		a.t.Add(a.t, big.NewInt(xs[i]))
	}
	var labs []string
	if fill != 0 {
		lo, hi := dates[0], dates[0]
		for _, d := range dates {
			if d < lo {
				lo = d
			}
			if d > hi {
				hi = d
			}
		}
		labs = allLabels(lo, hi, u, start, closing, naming)
	} else {
		for k := range agg {
			labs = append(labs, k)
		}
		sort.Strings(labs)
	}
	out := [][]string{}
	for _, lab := range labs {
		c, t := 0, new(big.Int)
		if a, ok := agg[lab]; ok {
			c, t = a.c, a.t
		}
		out = append(out, []string{lab, strconv.Itoa(c), bz.FmtAnsBig(t, S)})
	}
	return out, nil
}

func age(birth, on int) int {
	by, bm, bd := cal.FromOrd(birth)
	oy, om, od := cal.FromOrd(on)
	a := oy - by
	if om*100+od < bm*100+bd {
		a--
	}
	return a
}

func needBand(width, openFrom int) {
	if width < 1 || width > 100 {
		panic(bz.Invalid("幅は 1〜100 です", CodeBadBandWidth))
	}
	if openFrom < 0 || openFrom > ageMax {
		panic(bz.Invalid("まとめる年齢は 0〜200 です", CodeBadOpenFrom))
	}
	if openFrom > 0 && openFrom%width != 0 {
		panic(bz.Invalid("まとめる年齢は幅の倍数です", CodeBadOpenFrom))
	}
}

// AgeBand は年齢の階級の名前（0-9・10-19・…・openFrom+）。
func AgeBand(ageIn, width, openFrom int) (res string, err error) {
	res, err = ageBandRaw(ageIn, width, openFrom)
	if err != nil {
		err = comcodes.Look(err, lookAgeAgeBand, ageIn, width, openFrom)
	}
	return
}

// ageBandRaw は AgeBand の本体（エラーの文に「見る引数」を付ける前）。
func ageBandRaw(ageIn, width, openFrom int) (res string, err error) {
	defer bz.Catch(&err)
	if ageIn < 0 {
		panic(bz.Invalid("年齢が負です", CodeAgeNegative))
	}
	if ageIn > ageMax {
		panic(bz.RangeErr("年齢は 200 までです", CodeAgeTooLarge))
	}
	needBand(width, openFrom)
	if openFrom > 0 && ageIn >= openFrom {
		return fmt.Sprintf("%d+", openFrom), nil
	}
	lo := ageIn / width * width
	return fmt.Sprintf("%d-%d", lo, lo+width-1), nil
}

// ByAgeBand は生年月日の一覧の、基準日時点の年齢階級ごとの人数。結果は 階級|人数 の行（人数 0 の階級も並べる）。
func ByAgeBand(births []string, asof string, width, openFrom int) (res [][]string, err error) {
	res, err = byAgeBandRaw(births, asof, width, openFrom)
	if err != nil {
		err = comcodes.Look(err, lookAgeByAgeBand, births, asof, width, openFrom)
	}
	return
}

// byAgeBandRaw は ByAgeBand の本体（エラーの文に「見る引数」を付ける前）。
func byAgeBandRaw(births []string, asof string, width, openFrom int) (res [][]string, err error) {
	defer bz.Catch(&err)
	bz.NeedList(len(births), bz.NMax)
	on := pdate(asof)
	needBand(width, openFrom)
	ds := make([]int, len(births))
	for i, b := range births {
		ds[i] = pdate(b)
	}
	for _, d := range ds {
		if d > on {
			panic(bz.Invalid("基準日より後の生年月日があります", CodeBirthAfterBaseDate))
		}
	}
	if len(ds) == 0 {
		return [][]string{}, nil
	}
	ages := make([]int, len(ds))
	mx := -1 << 30
	for i, d := range ds {
		ages[i] = age(d, on)
		if ages[i] > mx {
			mx = ages[i]
		}
	}
	if mx > ageMax {
		panic(bz.RangeErr("年齢は 200 までです", CodeAgeTooLarge))
	}
	key := make([]int, len(ages))
	cnt := map[int]int{}
	lo, hi := 1<<30, -(1 << 30)
	for i, a := range ages {
		if openFrom > 0 && a >= openFrom {
			key[i] = openFrom
		} else {
			key[i] = int(bz.FloorDiv(int64(a), int64(width))) * width
		}
		if key[i] < lo {
			lo = key[i]
		}
		if key[i] > hi {
			hi = key[i]
		}
		cnt[key[i]]++
	}
	out := [][]string{}
	for k := lo; k <= hi; k += width {
		var lab string
		if openFrom > 0 && k >= openFrom {
			lab = fmt.Sprintf("%d+", openFrom)
		} else {
			lab = fmt.Sprintf("%d-%d", k, k+width-1)
		}
		out = append(out, []string{lab, strconv.Itoa(cnt[k])})
	}
	return out, nil
}

var histKnown = []string{"width", "start", "right"}

func classIndex(x, w, st int64, right int) int64 {
	q := x - st
	if right == 0 {
		return bz.FloorDiv(q, w)
	}
	return -bz.FloorDiv(-q, w) - 1
}

// Bins は度数分布（spec は width（必須）・start・right）。結果は 下限|上限|度数 の行。
func Bins(values []string, spec string) (res [][]string, err error) {
	res, err = binsRaw(values, spec)
	if err != nil {
		err = comcodes.Look(err, lookHistogramBins, values, spec)
	}
	return
}

// binsRaw は Bins の本体（エラーの文に「見る引数」を付ける前）。
func binsRaw(values []string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	sp := bz.ParseSpec(spec, histKnown, []string{"width"})
	wm, ws := bz.SDec(sp, "width")
	var sm int64
	ss := 0
	if sp.Has("start") {
		sm, ss = bz.SDec(sp, "start")
	}
	right := int(bz.SpecInt(sp, "right", 0, 1, 0))
	if wm <= 0 {
		panic(bz.InvalidAt("width", "階級の幅は正です", CodeBadClassWidth))
	}
	if len(xs) == 0 {
		return [][]string{}, nil
	}
	sh := maxInt(S, ws, ss)
	xs2 := bz.Realign(xs, S, sh)
	w := bz.Rescale(wm, ws, sh)
	st := bz.Rescale(sm, ss, sh)
	ks := make([]int64, len(xs2))
	k0, k1 := int64(1)<<62, -(int64(1) << 62)
	cnt := map[int64]int{}
	for i, x := range xs2 {
		ks[i] = classIndex(x, w, st, right)
		if ks[i] < k0 {
			k0 = ks[i]
		}
		if ks[i] > k1 {
			k1 = ks[i]
		}
		cnt[ks[i]]++
	}
	if k1-k0+1 > histMax {
		panic(bz.RangeErr("階級が多すぎます", CodeTooManyClasses))
	}
	out := [][]string{}
	for k := k0; k <= k1; k++ {
		lo := bz.CkBig(new(big.Int).Add(big.NewInt(st), new(big.Int).Mul(big.NewInt(k), big.NewInt(w))))
		hi := bz.CkBig(new(big.Int).Add(big.NewInt(lo), big.NewInt(w)))
		out = append(out, []string{bz.FmtDec(lo, sh), bz.FmtDec(hi, sh), strconv.Itoa(cnt[k])})
	}
	return out, nil
}

func maxInt(xs ...int) int {
	m := xs[0]
	for _, x := range xs {
		if x > m {
			m = x
		}
	}
	return m
}

// ClassOf は値の属する階級の下限・上限（[下限, 上限]）。
func ClassOf(value, width, start string, right int) (res []string, err error) {
	res, err = classOfRaw(value, width, start, right)
	if err != nil {
		err = comcodes.Look(err, lookHistogramClassOf, value, width, start, right)
	}
	return
}

// classOfRaw は ClassOf の本体（エラーの文に「見る引数」を付ける前）。
func classOfRaw(value, width, start string, right int) (res []string, err error) {
	defer bz.Catch(&err)
	vm, vs := bz.ParseDec(value)
	wm, ws := bz.ParseDec(width)
	sm, ss := bz.ParseDec(start)
	if right < 0 || right > 1 {
		panic(bz.Invalid("right は 0 か 1 です", comcodes.CodeBadEnum))
	}
	if wm <= 0 {
		panic(bz.Invalid("階級の幅は正です", CodeBadClassWidth))
	}
	sh := maxInt(vs, ws, ss)
	x := bz.Rescale(vm, vs, sh)
	w := bz.Rescale(wm, ws, sh)
	st := bz.Rescale(sm, ss, sh)
	k := classIndex(x, w, st, right)
	lo := bz.CkBig(new(big.Int).Add(big.NewInt(st), new(big.Int).Mul(big.NewInt(k), big.NewInt(w))))
	hi := bz.CkBig(new(big.Int).Add(big.NewInt(lo), big.NewInt(w)))
	return []string{bz.FmtDec(lo, sh), bz.FmtDec(hi, sh)}, nil
}

var (
	crossKnown = []string{"agg", "order", "total", "label"}
	groupKnown = []string{"order", "digits", "mode"}
)

func specStr(sp bz.Spec, name, def string) string {
	if v, ok := sp[name]; ok {
		return v
	}
	return def
}

// orderKeys は keys（出てきた順）を order（first か asc）で並べる。
func orderKeys(keys []string, order string) []string {
	out := append([]string(nil), keys...)
	if order != "first" {
		sort.Strings(out)
	}
	return out
}

// Crosstab はクロス集計（表は 行キー|列キー|金額。spec は agg（sum か count）・order・total・label）。
func Crosstab(table [][]string, spec string) (res [][]string, err error) {
	res, err = crosstabRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookCrossCrosstab, table, spec)
	}
	return
}

// crosstabRaw は Crosstab の本体（エラーの文に「見る引数」を付ける前）。
func crosstabRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, crossKnown, nil)
	agg := specStr(sp, "agg", "sum")
	order := specStr(sp, "order", "first")
	total := bz.SpecInt(sp, "total", 0, 1, 0)
	label := specStr(sp, "label", "合計")
	if agg != "sum" && agg != "count" {
		panic(bz.InvalidAt("agg", "agg は sum か count です", CodeBadAgg))
	}
	if order != "first" && order != "asc" {
		panic(bz.InvalidAt("order", "order は first か asc です", CodeBadOrder))
	}
	need := 2
	if agg == "sum" {
		need = 3
	}
	for _, r := range rows {
		if len(r) < need {
			panic(bz.Invalid("行の列が足りません", CodeRowTooShort))
		}
	}
	var xs []int64
	S := 0
	if agg == "sum" {
		xs, S = colDec(rows, 2)
	} else {
		xs = make([]int64, len(rows))
	}
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	rseen, cseen := map[string]bool{}, map[string]bool{}
	var rk, ckeys []string
	for _, r := range rows {
		if !rseen[r[0]] {
			rseen[r[0]] = true
			rk = append(rk, r[0])
		}
		if !cseen[r[1]] {
			cseen[r[1]] = true
			ckeys = append(ckeys, r[1])
		}
	}
	rkeys := orderKeys(rk, order)
	ckeys = orderKeys(ckeys, order)
	cell := map[[2]string]*big.Int{}
	for i, r := range rows {
		key := [2]string{r[0], r[1]}
		c, ok := cell[key]
		if !ok {
			c = new(big.Int)
			cell[key] = c
		}
		if agg == "sum" {
			c.Add(c, big.NewInt(xs[i]))
		} else {
			c.Add(c, big.NewInt(1))
		}
	}
	f := func(v *big.Int) string {
		if agg == "sum" {
			return bz.FmtAnsBig(v, S)
		}
		return strconv.FormatInt(bz.CkBig(v), 10)
	}
	head := append([]string{""}, ckeys...)
	if total != 0 {
		head = append(head, label)
	}
	out := [][]string{head}
	coltot := make([]*big.Int, len(ckeys))
	for j := range coltot {
		coltot[j] = new(big.Int)
	}
	grand := new(big.Int)
	for _, rkey := range rkeys {
		line := []string{rkey}
		rt := new(big.Int)
		for j, ckey := range ckeys {
			v := cell[[2]string{rkey, ckey}]
			if v == nil {
				v = new(big.Int)
			}
			line = append(line, f(v))
			rt.Add(rt, v)
			coltot[j].Add(coltot[j], v)
		}
		grand.Add(grand, rt)
		if total != 0 {
			line = append(line, f(rt))
		}
		out = append(out, line)
	}
	if total != 0 {
		line := []string{label}
		for _, v := range coltot {
			line = append(line, f(v))
		}
		line = append(line, f(grand))
		out = append(out, line)
	}
	return out, nil
}

// GroupBy はキーごとの件数・合計・最小・最大・平均（表は キー|金額）。
func GroupBy(table [][]string, spec string) (res [][]string, err error) {
	res, err = groupByRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookGroupGroupBy, table, spec)
	}
	return
}

// groupByRaw は GroupBy の本体（エラーの文に「見る引数」を付ける前）。
func groupByRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, groupKnown, nil)
	order := specStr(sp, "order", "first")
	d := int(bz.SpecInt(sp, "digits", 0, int64(bz.DigFrac), 2))
	m := int(bz.SpecInt(sp, "mode", 0, 3, 1))
	if order != "first" && order != "asc" {
		panic(bz.InvalidAt("order", "order は first か asc です", CodeBadOrder))
	}
	xs, S := colDec(rows, 1)
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	g := map[string][]int64{}
	var keys []string
	for i, r := range rows {
		if _, ok := g[r[0]]; !ok {
			keys = append(keys, r[0])
		}
		g[r[0]] = append(g[r[0]], xs[i])
	}
	out := [][]string{}
	for _, key := range orderKeys(keys, order) {
		v := g[key]
		t := new(big.Int)
		lo, hi := v[0], v[0]
		for _, x := range v {
			t.Add(t, big.NewInt(x))
			if x < lo {
				lo = x
			}
			if x > hi {
				hi = x
			}
		}
		avg := bz.ScaledDiv(t, big.NewInt(int64(len(v))), S, d, m)
		out = append(out, []string{key, strconv.Itoa(len(v)), bz.FmtAnsBig(t, S), bz.FmtDec(lo, S), bz.FmtDec(hi, S), bz.FmtDec(avg, d)})
	}
	return out, nil
}
