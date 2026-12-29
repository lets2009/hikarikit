package ranking

import (
	"math/big"
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// colDec は表の c 列目（0 始まり）を小数として読み、共通の桁数にそろえる。行の列が足りなければ !INVALID。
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

func need01(v int) int {
	if v < 0 || v > 1 {
		panic(bz.Invalid("0 か 1 です", comcodes.CodeBadEnum))
	}
	return v
}

func needTies(v int) int {
	if v < 0 || v > 3 {
		panic(bz.Invalid("同順位の付け方は 0〜3 です", comcodes.CodeBadEnum))
	}
	return v
}

// orderIdx は順位づけの並び（順位 1 が先頭）。同じ値は入力の順。
func orderIdx(xs []int64, order int) []int {
	idx := make([]int, len(xs))
	for i := range idx {
		idx[i] = i
	}
	sort.SliceStable(idx, func(a, b int) bool {
		if order == 0 {
			return xs[idx[a]] > xs[idx[b]]
		}
		return xs[idx[a]] < xs[idx[b]]
	})
	return idx
}

// ranks は各要素の順位（文字列）を入力の順に返す。
func ranks(xs []int64, order, ties int) ([]string, []int) {
	idx := orderIdx(xs, order)
	out := make([]string, len(xs))
	pos, dense := 0, 0
	for pos < len(idx) {
		q := pos
		for q < len(idx) && xs[idx[q]] == xs[idx[pos]] {
			q++
		}
		dense++
		k := q - pos
		for t := pos; t < q; t++ {
			var r string
			switch ties {
			case 0:
				r = strconv.Itoa(pos + 1)
			case 1:
				r = strconv.Itoa(dense)
			case 2:
				v2 := 2*(pos+1) + k - 1
				r = strconv.Itoa(v2/2) + "."
				if v2%2 == 1 {
					r += "5"
				} else {
					r += "0"
				}
			default:
				r = strconv.Itoa(t + 1)
			}
			out[idx[t]] = r
		}
		pos = q
	}
	return out, idx
}

// ss は n·Σ(x−x0)² − (Σ(x−x0))² と Σ(x−x0)。
func ss(xs []int64) (*big.Int, *big.Int) {
	n := big.NewInt(int64(len(xs)))
	t, q := new(big.Int), new(big.Int)
	for _, x := range xs {
		r := big.NewInt(x - xs[0])
		t.Add(t, r)
		q.Add(q, new(big.Int).Mul(r, r))
	}
	w := new(big.Int).Mul(n, q)
	w.Sub(w, new(big.Int).Mul(t, t))
	return w, t
}

// Rank は順位づけ（order 0 は大きい順・1 は小さい順。ties 0 は同順位は先頭の順位・1 は詰める・2 は平均・3 は入力の順）。
func Rank(values []string, order, ties int) (res []string, err error) {
	res, err = rankRaw(values, order, ties)
	if err != nil {
		err = comcodes.Look(err, lookRankRank, values, order, ties)
	}
	return
}

// rankRaw は Rank の本体（エラーの文に「見る引数」を付ける前）。
func rankRaw(values []string, order, ties int) (res []string, err error) {
	defer bz.Catch(&err)
	xs, _ := bz.ParseDList(values, bz.NMax)
	o, t := need01(order), needTies(ties)
	r, _ := ranks(xs, o, t)
	return r, nil
}

// RankTable は表（0 列目が名前・1 列目が値）の順位づけ。結果は 名前|値|順位 の行を順位の順に。
func RankTable(table [][]string, order, ties int) (res [][]string, err error) {
	res, err = rankTableRaw(table, order, ties)
	if err != nil {
		err = comcodes.Look(err, lookRankRankTable, table, order, ties)
	}
	return
}

// rankTableRaw は RankTable の本体（エラーの文に「見る引数」を付ける前）。
func rankTableRaw(table [][]string, order, ties int) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	o, t := need01(order), needTies(ties)
	xs, _ := colDec(rows, 1)
	rk, idx := ranks(xs, o, t)
	out := [][]string{}
	for _, i := range idx {
		out = append(out, []string{rows[i][0], rows[i][1], rk[i]})
	}
	return out, nil
}

// TopN は上位 n 件（同順位を含めるなら withTies）。結果は 順位|名前|値 の行。
func TopN(table [][]string, n int, order int, withTies bool) (res [][]string, err error) {
	res, err = topNRaw(table, n, order, withTies)
	if err != nil {
		err = comcodes.Look(err, lookRankTopN, table, n, order, withTies)
	}
	return
}

// topNRaw は TopN の本体（エラーの文に「見る引数」を付ける前）。
func topNRaw(table [][]string, n int, order int, withTies bool) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	if n < 0 {
		panic(bz.Invalid("件数が負です", CodeTopNNegative))
	}
	if n > bz.NMax {
		panic(bz.RangeErr("件数が多すぎます", CodeTopNTooLarge))
	}
	o := need01(order)
	xs, _ := colDec(rows, 1)
	rk, idx := ranks(xs, o, 0)
	if n == 0 || len(rows) == 0 {
		return [][]string{}, nil
	}
	cut := n
	if len(idx) < cut {
		cut = len(idx)
	}
	if withTies {
		for cut < len(idx) && xs[idx[cut]] == xs[idx[cut-1]] {
			cut++
		}
	}
	out := [][]string{}
	for _, i := range idx[:cut] {
		out = append(out, []string{rk[i], rows[i][0], rows[i][1]})
	}
	return out, nil
}

// PercentRank は百分位順位。一覧が 2 件未満・値が一覧に無いときは (空文字, false, nil)。
func PercentRank(values []string, value string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = percentRankRaw(values, value, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRankPercentRank, values, value, digits, mode)
	}
	return
}

// percentRankRaw は PercentRank の本体（エラーの文に「見る引数」を付ける前）。
func percentRankRaw(values []string, value string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	vm, vs := bz.ParseDec(value)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	S2 := S
	if vs > S2 {
		S2 = vs
	}
	xs2 := bz.Realign(xs, S, S2)
	v2 := bz.Rescale(vm, vs, S2)
	n := len(xs2)
	found := false
	for _, x := range xs2 {
		if x == v2 {
			found = true
			break
		}
	}
	if n < 2 || !found {
		return "", false, nil
	}
	less := int64(0)
	for _, x := range xs2 {
		if x < v2 {
			less++
		}
	}
	return bz.FmtDec(bz.ScaledDiv(big.NewInt(less*100), big.NewInt(int64(n-1)), 0, d, m), d), true, nil
}

// DeviationScore は偏差値（50 + 10 × (x − 平均) ÷ 標準偏差）。
func DeviationScore(values []string, digits, mode int) (res []string, err error) {
	res, err = deviationScoreRaw(values, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRankDeviationScore, values, digits, mode)
	}
	return
}

// deviationScoreRaw は DeviationScore の本体（エラーの文に「見る引数」を付ける前）。
func deviationScoreRaw(values []string, digits, mode int) (res []string, err error) {
	defer bz.Catch(&err)
	xs, _ := bz.ParseDList(values, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	n := len(xs)
	if n == 0 {
		return []string{}, nil
	}
	w, tt := ss(xs)
	out := make([]string, 0, n)
	base := big.NewInt(50 * bz.Pow10(d))
	for _, x := range xs {
		if w.Sign() == 0 {
			out = append(out, bz.FmtDec(base.Int64(), d))
			continue
		}
		dev := new(big.Int).Mul(big.NewInt(int64(n)), big.NewInt(x-xs[0]))
		dev.Sub(dev, tt)
		v := bz.SqrtRatioRound(new(big.Int).Mul(dev, dev), w, d+1, m)
		bv := big.NewInt(v)
		if dev.Sign() < 0 {
			bv.Neg(bv)
		}
		out = append(out, bz.FmtAnsBig(bv.Add(bv, base), d))
	}
	return out, nil
}

// pct2 は spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前。
func pct2(sp bz.Spec, name string) int64 {
	mm, sc := bz.SDec(sp, name)
	if sc > 2 {
		panic(bz.InvalidAt(name, "小数点以下は 2 桁までです", CodePercentTooManyDecimals))
	}
	return mm * bz.Pow10(2-sc)
}

func pct2Arg(s string) int64 {
	mm, sc := bz.ParseDec(s)
	if sc > 2 {
		panic(bz.Invalid("小数点以下は 2 桁までです", CodePercentTooManyDecimals))
	}
	return mm * bz.Pow10(2-sc)
}

var abcKnown = []string{"a", "b", "edge", "digits", "mode"}

// AbcClassify は ABC 分析（表は 名前|金額。spec は a・b（累積構成比の境目 %）・edge・digits・mode）。
// 結果は 順位|名前|金額|構成比|累積構成比|区分 の行を金額の大きい順に。
func AbcClassify(table [][]string, spec string) (res [][]string, err error) {
	res, err = abcClassifyRaw(table, spec)
	if err != nil {
		err = comcodes.Look(err, lookAbcClassify, table, spec)
	}
	return
}

// abcClassifyRaw は AbcClassify の本体（エラーの文に「見る引数」を付ける前）。
func abcClassifyRaw(table [][]string, spec string) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	sp := bz.ParseSpec(spec, abcKnown, []string{"a", "b"})
	a100 := pct2(sp, "a") // 境目は会社・業界ごとに違うので既定値を持たない
	b100 := pct2(sp, "b")
	if !(0 < a100 && a100 < b100 && b100 <= 10000) {
		panic(bz.InvalidAt("b", "境目は 0 < a < b <= 100 です", CodeBadAbcBoundary))
	}
	edge := bz.SpecInt(sp, "edge", 0, 1, 0)
	d := int(bz.SpecInt(sp, "digits", 0, int64(bz.DigFrac), 2))
	m := int(bz.SpecInt(sp, "mode", 0, 3, 1))
	xs, S := colDec(rows, 1)
	for _, x := range xs {
		if x < 0 {
			panic(bz.Invalid("金額が負です", CodeNegativeAmount))
		}
	}
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	total := big.NewInt(0)
	for _, x := range xs {
		total.Add(total, big.NewInt(x))
	}
	if total.Sign() == 0 {
		panic(bz.Invalid("合計が 0 です", CodeTotalZero))
	}
	idx := make([]int, len(xs))
	for i := range idx {
		idx[i] = i
	}
	sort.SliceStable(idx, func(a, b int) bool { return xs[idx[a]] > xs[idx[b]] })
	out := [][]string{}
	cum := big.NewInt(0)
	aT := new(big.Int).Mul(big.NewInt(a100), total)
	bT := new(big.Int).Mul(big.NewInt(b100), total)
	hundred := big.NewInt(100)
	for k, i := range idx {
		before := new(big.Int).Set(cum)
		cum.Add(cum, big.NewInt(xs[i]))
		ref := cum
		if edge != 0 {
			ref = before
		}
		lhs := new(big.Int).Mul(ref, big.NewInt(10000))
		var cls string
		if edge == 0 {
			switch {
			case lhs.Cmp(aT) <= 0:
				cls = "A"
			case lhs.Cmp(bT) <= 0:
				cls = "B"
			default:
				cls = "C"
			}
		} else {
			switch {
			case lhs.Cmp(aT) < 0:
				cls = "A"
			case lhs.Cmp(bT) < 0:
				cls = "B"
			default:
				cls = "C"
			}
		}
		share := bz.ScaledDiv(new(big.Int).Mul(big.NewInt(xs[i]), hundred), total, 0, d, m)
		cs := bz.ScaledDiv(new(big.Int).Mul(cum, hundred), total, 0, d, m)
		out = append(out, []string{strconv.Itoa(k + 1), rows[i][0], bz.FmtDec(xs[i], S), bz.FmtDec(share, d), bz.FmtDec(cs, d), cls})
	}
	return out, nil
}

// AbcSummary は classify の結果の区分ごとの集計（件数・金額・構成比）。合計が 0 なら (nil, false, nil)。
func AbcSummary(result [][]string, digits, mode int) (res [][]string, ok bool, err error) {
	res, ok, err = abcSummaryRaw(result, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookAbcSummary, result, digits, mode)
	}
	return
}

// abcSummaryRaw は AbcSummary の本体（エラーの文に「見る引数」を付ける前）。
func abcSummaryRaw(result [][]string, digits, mode int) (res [][]string, ok bool, err error) {
	defer bz.Catch(&err)
	rows := result
	bz.NeedRows(len(rows), bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	xs, S := colDec(rows, 2)
	for _, r := range rows {
		if len(r) < 6 || (r[5] != "A" && r[5] != "B" && r[5] != "C") {
			panic(bz.Invalid("classify の結果の形ではありません", CodeBadClassifyResult))
		}
	}
	cnt := map[string]int{}
	amt := map[string]*big.Int{"A": new(big.Int), "B": new(big.Int), "C": new(big.Int)}
	total := new(big.Int)
	for i, r := range rows {
		cnt[r[5]]++
		amt[r[5]].Add(amt[r[5]], big.NewInt(xs[i]))
		total.Add(total, big.NewInt(xs[i]))
	}
	if total.Sign() == 0 {
		return nil, false, nil
	}
	out := [][]string{}
	for _, c := range []string{"A", "B", "C"} {
		share := bz.ScaledDiv(new(big.Int).Mul(amt[c], big.NewInt(100)), total, 0, d, m)
		out = append(out, []string{c, strconv.Itoa(cnt[c]), bz.FmtAnsBig(amt[c], S), bz.FmtDec(share, d)})
	}
	return out, true, nil
}

// AbcParetoCount は累積構成比が pct（%）に達するまでの件数。合計が 0 なら (0, false, nil)。
func AbcParetoCount(values []string, pct string) (res int, ok bool, err error) {
	res, ok, err = abcParetoCountRaw(values, pct)
	if err != nil {
		err = comcodes.Look(err, lookAbcParetoCount, values, pct)
	}
	return
}

// abcParetoCountRaw は AbcParetoCount の本体（エラーの文に「見る引数」を付ける前）。
func abcParetoCountRaw(values []string, pct string) (res int, ok bool, err error) {
	defer bz.Catch(&err)
	xs, _ := bz.ParseDList(values, bz.NMax)
	p := pct2Arg(pct)
	if !(0 < p && p <= 10000) {
		panic(bz.Invalid("累積構成比は 0 より大きく 100 以下です", CodeBadParetoPercent))
	}
	for _, x := range xs {
		if x < 0 {
			panic(bz.Invalid("金額が負です", CodeNegativeAmount))
		}
	}
	total := new(big.Int)
	for _, x := range xs {
		total.Add(total, big.NewInt(x))
	}
	if total.Sign() == 0 {
		return 0, false, nil
	}
	ys := append([]int64(nil), xs...)
	sort.Slice(ys, func(i, j int) bool { return ys[i] > ys[j] })
	cum := new(big.Int)
	pT := new(big.Int).Mul(big.NewInt(p), total)
	for k := 0; ; k++ { // p は 10000 以下なので、全部足せば（cum = total）必ずしきい値に届き、ここで返す
		cum.Add(cum, big.NewInt(ys[k]))
		if new(big.Int).Mul(cum, big.NewInt(10000)).Cmp(pT) >= 0 {
			return k + 1, true, nil
		}
	}
}
