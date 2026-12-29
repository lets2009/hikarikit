package ratio

import (
	"math/big"
	"sort"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

var units = [3]int64{100, 1000, 1}

func bi(x int64) *big.Int { return big.NewInt(x) }

// decRatio は (mn/10^sn) ÷ (md/10^sd) × factor を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。md != 0。
func decRatio(mn *big.Int, sn int, md *big.Int, sd int, factor int64, d, mode int) int64 {
	num := new(big.Int).Mul(mn, bi(factor))
	den := new(big.Int).Set(md)
	if den.Sign() < 0 {
		num.Neg(num)
		den.Neg(den)
	}
	return bz.DivRound(num, den, d+sd-sn, mode)
}

func dr(mn int64, sn int, md int64, sd int, factor int64, d, mode int) int64 {
	return decRatio(bi(mn), sn, bi(md), sd, factor, d, mode)
}

func sumBig(xs []int64) *big.Int {
	t := new(big.Int)
	for _, x := range xs {
		t.Add(t, bi(x))
	}
	return t
}

func colDec(rows [][]string, c int) ([]int64, int) {
	ms := make([]int64, len(rows))
	scs := make([]int, len(rows))
	for i, r := range rows {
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

func needFlag(v int) int {
	if v < 0 || v > 1 {
		panic(bz.Invalid("0 か 1 です", comcodes.CodeBadEnum))
	}
	return v
}

func allDigits(s string) bool { return bz.IsASCIIDigits(s) }

func atoi(s string) int64 { return bz.ParseInt(s, bz.NoLo, bz.NoHi, "") }

// seriesKey は期の書き方（YYYY か YYYY-MM）→ (種類, 番号)。
func seriesKey(s string) (int, int64) {
	if len(s) == 4 && allDigits(s) {
		y := atoi(s)
		if y < 1 {
			panic(bz.RangeErr("0000 年は扱えません", CodeYearZero))
		}
		return 0, y
	}
	if len(s) == 7 && s[4] == '-' && allDigits(s[:4]) && allDigits(s[5:]) {
		y, mo := atoi(s[:4]), atoi(s[5:])
		if mo < 1 || mo > 12 {
			panic(bz.Invalid("月が不正です", CodeBadPeriodMonth))
		}
		if y < 1 {
			panic(bz.RangeErr("0000 年は扱えません", CodeYearZero))
		}
		return 1, y*12 + mo - 1
	}
	panic(bz.Invalid("期の書き方が不正です", CodeBadPeriodText))
}

// Percent は割合（unit 0 は百分率・1 は千分率・2 は倍率）。分母が 0 なら (空文字, false, nil)。
func Percent(numer, denom string, unit, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = percentRaw(numer, denom, unit, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRatePercent, numer, denom, unit, digits, mode)
	}
	return
}

// percentRaw は Percent の本体（エラーの文に「見る引数」を付ける前）。
func percentRaw(numer, denom string, unit, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	nm, ns := bz.ParseDec(numer)
	dm, ds := bz.ParseDec(denom)
	if unit < 0 || unit > 2 {
		panic(bz.Invalid("単位は 0〜2 です", comcodes.CodeBadEnum))
	}
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if dm == 0 {
		return "", false, nil
	}
	return bz.FmtDec(dr(nm, ns, dm, ds, units[unit], d, m), d), true, nil
}

// Share は構成比（百分率）の一覧。合計が 0 なら (nil, false, nil)。
func Share(values []string, digits, mode int) (res []string, ok bool, err error) {
	res, ok, err = shareRaw(values, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRateShare, values, digits, mode)
	}
	return
}

// shareRaw は Share の本体（エラーの文に「見る引数」を付ける前）。
func shareRaw(values []string, digits, mode int) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return []string{}, true, nil
	}
	total := sumBig(xs)
	if total.Sign() == 0 {
		return nil, false, nil
	}
	out := make([]string, len(xs))
	for i, x := range xs {
		out[i] = bz.FmtDec(decRatio(bi(x), S, total, S, 100, d, m), d)
	}
	return out, true, nil
}

// ShareFit は合計がちょうど 100 になる構成比（最大剰余法）。合計が 0 なら (nil, false, nil)。
func ShareFit(values []string, digits int) (res []string, ok bool, err error) {
	res, ok, err = shareFitRaw(values, digits)
	if err != nil {
		err = comcodes.Look(err, lookRateShareFit, values, digits)
	}
	return
}

// shareFitRaw は ShareFit の本体（エラーの文に「見る引数」を付ける前）。
func shareFitRaw(values []string, digits int) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, _ := bz.ParseDList(values, bz.NMax)
	d := bz.PDigits(digits)
	for _, x := range xs {
		if x < 0 {
			panic(bz.Invalid("値が負です", CodeNegativeValue))
		}
	}
	if len(xs) == 0 {
		return []string{}, true, nil
	}
	total := sumBig(xs)
	if total.Sign() == 0 {
		return nil, false, nil
	}
	u := 100 * bz.Pow10(d)
	fl := make([]*big.Int, len(xs))
	rem := make([]*big.Int, len(xs))
	sumFl := new(big.Int)
	for i, x := range xs {
		q, r := new(big.Int).QuoRem(new(big.Int).Mul(bi(x), bi(u)), total, new(big.Int))
		fl[i], rem[i] = q, r
		sumFl.Add(sumFl, q)
	}
	left := new(big.Int).Sub(bi(u), sumFl).Int64()
	order := make([]int, len(xs))
	for i := range order {
		order[i] = i
	}
	sort.SliceStable(order, func(a, b int) bool { return rem[order[a]].Cmp(rem[order[b]]) > 0 })
	for k := int64(0); k < left && k < int64(len(order)); k++ {
		fl[order[k]].Add(fl[order[k]], bi(1))
	}
	out := make([]string, len(xs))
	for i, v := range fl {
		out[i] = bz.FmtDec(v.Int64(), d)
	}
	return out, true, nil
}

func absI(x int64) int64 {
	if x < 0 {
		return -x
	}
	return x
}

// Growth は伸び率（百分率）。前の値が 0 なら (空文字, false, nil)。
func Growth(current, previous string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = growthRaw(current, previous, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRateGrowth, current, previous, digits, mode)
	}
	return
}

// growthRaw は Growth の本体（エラーの文に「見る引数」を付ける前）。
func growthRaw(current, previous string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	cm, cs := bz.ParseDec(current)
	pm, ps := bz.ParseDec(previous)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	s := cs
	if ps > s {
		s = ps
	}
	c, p := bz.Rescale(cm, cs, s), bz.Rescale(pm, ps, s)
	if p == 0 {
		return "", false, nil
	}
	return bz.FmtDec(dr(c-p, s, absI(p), s, 100, d, m), d), true, nil
}

// Achievement は達成率（百分率）。cap が空でなければ上限。目標が 0 なら (空文字, false, nil)。
func Achievement(actual, target, capStr string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = achievementRaw(actual, target, capStr, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRateAchievement, actual, target, capStr, digits, mode)
	}
	return
}

// achievementRaw は Achievement の本体（エラーの文に「見る引数」を付ける前）。
func achievementRaw(actual, target, capStr string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	am, as := bz.ParseDec(actual)
	tm, ts := bz.ParseDec(target)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	var capv *big.Int
	if capStr != "" {
		cm, cs := bz.ParseDec(capStr)
		if cm < 0 {
			panic(bz.Invalid("上限が負です", CodeNegativeValue))
		}
		capv = bz.DivRoundNock(bi(cm), bi(1), d-cs, m) // 上限は 64 ビットに入らなくてよい（比べるだけ）
	}
	if am < 0 || tm < 0 {
		panic(bz.Invalid("実績・目標が負です", CodeNegativeValue))
	}
	if tm == 0 {
		return "", false, nil
	}
	v := dr(am, as, tm, ts, 100, d, m)
	if capv != nil && bi(v).Cmp(capv) > 0 {
		return bz.FmtAnsBig(capv, d), true, nil
	}
	return bz.FmtAns(v, d), true, nil
}

// Contribution は寄与度（kind 0 は前の合計に対する寄与度・1 は増減の合計に対する寄与率）。分母が 0 なら (nil, false, nil)。
func Contribution(current, previous []string, kind, digits, mode int) (res []string, ok bool, err error) {
	res, ok, err = contributionRaw(current, previous, kind, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRateContribution, current, previous, kind, digits, mode)
	}
	return
}

// contributionRaw は Contribution の本体（エラーの文に「見る引数」を付ける前）。
func contributionRaw(current, previous []string, kind, digits, mode int) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	cs, sc := bz.ParseDList(current, bz.NMax)
	ps, sp := bz.ParseDList(previous, bz.NMax)
	k := needFlag(kind)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(cs) != len(ps) {
		panic(bz.Invalid("件数が違います", CodeCountMismatch))
	}
	if len(cs) == 0 {
		return []string{}, true, nil
	}
	s := sc
	if sp > s {
		s = sp
	}
	cs2, ps2 := bz.Realign(cs, sc, s), bz.Realign(ps, sp, s)
	cAll, pAll := sumBig(cs2), sumBig(ps2)
	den := pAll
	if k != 0 {
		den = new(big.Int).Sub(cAll, pAll)
	}
	if den.Sign() == 0 {
		return nil, false, nil
	}
	out := make([]string, len(cs2))
	for i := range cs2 {
		out[i] = bz.FmtDec(decRatio(bi(cs2[i]-ps2[i]), s, den, s, 100, d, m), d)
	}
	return out, true, nil
}

// SeriesChange は期の表（期|値）の、lag 期前との比と伸び率。結果は 期|値|lag 期前|比|伸び率 の行。
func SeriesChange(table [][]string, lag, digits, mode int) (res [][]string, err error) {
	res, err = seriesChangeRaw(table, lag, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookRateSeriesChange, table, lag, digits, mode)
	}
	return
}

// seriesChangeRaw は SeriesChange の本体（エラーの文に「見る引数」を付ける前）。
func seriesChangeRaw(table [][]string, lag, digits, mode int) (res [][]string, err error) {
	defer bz.Catch(&err)
	rows := table
	bz.NeedRows(len(rows), bz.NMax)
	if lag < 1 || lag > 1200 {
		panic(bz.Invalid("期数は 1〜1200 です", CodeBadLag))
	}
	d, m := bz.PDigits(digits), bz.PMode(mode)
	for _, r := range rows {
		if len(r) < 2 {
			panic(bz.Invalid("行の列が足りません", CodeRowTooShort))
		}
	}
	kinds := make([]int, len(rows))
	idxs := make([]int64, len(rows))
	for i, r := range rows {
		kinds[i], idxs[i] = seriesKey(r[0])
	}
	xs, S := colDec(rows, 1)
	if len(rows) == 0 {
		return [][]string{}, nil
	}
	for _, k := range kinds {
		if k != kinds[0] {
			panic(bz.Invalid("期の書き方がそろっていません", CodePeriodStyleMixed))
		}
	}
	pos := map[int64]int64{}
	for i, idx := range idxs {
		if _, dup := pos[idx]; dup {
			panic(bz.Invalid("同じ期が 2 回あります", CodeDuplicatePeriod))
		}
		pos[idx] = xs[i]
	}
	out := [][]string{}
	for i, r := range rows {
		x := xs[i]
		base, ok := pos[idxs[i]-int64(lag)]
		switch {
		case !ok:
			out = append(out, []string{r[0], bz.FmtDec(x, S), "", "", ""})
		case base == 0:
			out = append(out, []string{r[0], bz.FmtDec(x, S), bz.FmtDec(base, S), "", ""})
		default:
			ratio := dr(x, S, base, S, 100, d, m)
			growth := dr(x-base, S, absI(base), S, 100, d, m)
			out = append(out, []string{r[0], bz.FmtDec(x, S), bz.FmtDec(base, S), bz.FmtDec(ratio, d), bz.FmtDec(growth, d)})
		}
	}
	return out, nil
}

// MovingAverage は移動平均（partial 0 は窓がそろわない所を空に・1 は足りる分で平均）。
func MovingAverage(values []string, window, partial, digits, mode int) (res []string, err error) {
	res, err = movingAverageRaw(values, window, partial, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookSeriesMovingAverage, values, window, partial, digits, mode)
	}
	return
}

// movingAverageRaw は MovingAverage の本体（エラーの文に「見る引数」を付ける前）。
func movingAverageRaw(values []string, window, partial, digits, mode int) (res []string, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if window < 1 || window > bz.NMax {
		panic(bz.Invalid("窓は 1〜100000 です", CodeBadWindow))
	}
	pt := needFlag(partial)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	pre := make([]*big.Int, len(xs)+1)
	pre[0] = new(big.Int)
	for i, x := range xs {
		pre[i+1] = new(big.Int).Add(pre[i], bi(x))
	}
	out := make([]string, 0, len(xs))
	for i := range xs {
		lo := i - window + 1
		if lo < 0 {
			lo = 0
		}
		cnt := i - lo + 1
		if cnt < window && pt == 0 {
			out = append(out, "")
		} else {
			out = append(out, bz.FmtDec(bz.DivRound(new(big.Int).Sub(pre[i+1], pre[lo]), bi(int64(cnt)), d-S, m), d))
		}
	}
	return out, nil
}

// Cumulative は累計。
func Cumulative(values []string) (res []string, err error) {
	res, err = cumulativeRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookSeriesCumulative, values)
	}
	return
}

// cumulativeRaw は Cumulative の本体（エラーの文に「見る引数」を付ける前）。
func cumulativeRaw(values []string) (res []string, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	out := make([]string, 0, len(xs))
	t := new(big.Int)
	for _, x := range xs {
		t.Add(t, bi(x))
		out = append(out, bz.FmtAnsBig(t, S))
	}
	return out, nil
}

// CumulativeShare は累計の構成比（百分率）。合計が 0 なら (nil, false, nil)。
func CumulativeShare(values []string, digits, mode int) (res []string, ok bool, err error) {
	res, ok, err = cumulativeShareRaw(values, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookSeriesCumulativeShare, values, digits, mode)
	}
	return
}

// cumulativeShareRaw は CumulativeShare の本体（エラーの文に「見る引数」を付ける前）。
func cumulativeShareRaw(values []string, digits, mode int) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return []string{}, true, nil
	}
	total := sumBig(xs)
	if total.Sign() == 0 {
		return nil, false, nil
	}
	out := make([]string, 0, len(xs))
	t := new(big.Int)
	for _, x := range xs {
		t.Add(t, bi(x))
		out = append(out, bz.FmtDec(decRatio(t, S, total, S, 100, d, m), d))
	}
	return out, true, nil
}

// Index は指数（基準の位置の値を 100 とする）。基準の値が 0 なら (nil, false, nil)。
func Index(values []string, basePos, digits, mode int) (res []string, ok bool, err error) {
	res, ok, err = indexRaw(values, basePos, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookSeriesIndex, values, basePos, digits, mode)
	}
	return
}

// indexRaw は Index の本体（エラーの文に「見る引数」を付ける前）。
func indexRaw(values []string, basePos, digits, mode int) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if basePos < 1 {
		panic(bz.Invalid("基準の位置は 1 以上です", CodeBadBasePosition))
	}
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if basePos > len(xs) {
		panic(bz.Invalid("基準の位置が件数を超えています", CodeBadBasePosition))
	}
	base := xs[basePos-1]
	if base == 0 {
		return nil, false, nil
	}
	out := make([]string, len(xs))
	for i, x := range xs {
		out[i] = bz.FmtDec(dr(x, S, base, S, 100, d, m), d)
	}
	return out, true, nil
}
