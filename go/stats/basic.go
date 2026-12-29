package stats

import (
	"math/big"
	"sort"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

func modeCounts(xs []int64) map[int64]int {
	cnt := map[int64]int{}
	for _, x := range xs {
		cnt[x]++
	}
	return cnt
}

func sortedCopy(xs []int64) []int64 {
	ys := append([]int64(nil), xs...)
	sort.Slice(ys, func(i, j int) bool { return ys[i] < ys[j] })
	return ys
}

// quantileRat は昇順の ys（整数）の p=a/b 分位を有理数 (分子, 分母) で返す。方法 1〜9 は Hyndman & Fan (1996)。
// 途中の積（値 × 分母）は 64 ビットを超えてよいので、分子は多倍長。
func quantileRat(ys []int64, a, b int64, method int) (*big.Int, int64) {
	n := int64(len(ys))
	X := func(k int64) int64 {
		if k < 1 {
			return ys[0]
		}
		if k > n {
			return ys[n-1]
		}
		return ys[k-1]
	}
	one := func(v int64) (*big.Int, int64) { return big.NewInt(v), 1 }
	switch method {
	case 1:
		return one(X((n*a + b - 1) / b))
	case 2:
		na := n * a
		if na%b == 0 {
			j := na / b
			return new(big.Int).Add(big.NewInt(X(j)), big.NewInt(X(j+1))), 2
		}
		return one(X((na + b - 1) / b))
	case 3:
		H := 2*n*a - b
		D2 := 2 * b
		j, r := bz.FloorDiv(H, D2), bz.FloorMod(H, D2)
		if r == 0 && bz.FloorMod(j, 2) == 0 {
			return one(X(j))
		}
		return one(X(j + 1))
	}
	na := n * a
	var H, Dn int64
	switch method {
	case 4:
		H, Dn = na, b
	case 5:
		H, Dn = 2*na+b, 2*b
	case 6:
		H, Dn = (n+1)*a, b
	case 7:
		H, Dn = (n-1)*a+b, b
	case 8:
		H, Dn = (3*n+1)*a+b, 3*b
	default:
		H, Dn = (8*n+2)*a+3*b, 8*b
	}
	j, r := bz.FloorDiv(H, Dn), bz.FloorMod(H, Dn)
	num := new(big.Int).Mul(big.NewInt(X(j)), big.NewInt(Dn-r))
	num.Add(num, new(big.Int).Mul(big.NewInt(X(j+1)), big.NewInt(r)))
	return num, Dn
}

// parseP は分位の位置 p（0〜1 の小数。小数点以下 4 桁まで）→ (分子, 分母)。
func parseP(p string) (int64, int64) {
	m, s := bz.ParseDec(p)
	if s > 4 || m < 0 || m > bz.Pow10(s) {
		panic(bz.Invalid("位置は 0〜1（小数点以下 4 桁まで）です", CodeBadQuantilePosition))
	}
	return m, bz.Pow10(s)
}

func needMethod(method int) int {
	if method < 1 || method > 9 {
		panic(bz.Invalid("方法は 1〜9 です", comcodes.CodeBadEnum))
	}
	return method
}

func needFlag(v int) int {
	if v < 0 || v > 1 {
		panic(bz.Invalid("0 か 1 です", comcodes.CodeBadEnum))
	}
	return v
}

// ss は n·Σ(x−x0)² − (Σ(x−x0))²（x0 は先頭の値）。n² × 分散（母集団）に等しい。
func ss(xs []int64) *big.Int {
	n := big.NewInt(int64(len(xs)))
	t := new(big.Int)
	q := new(big.Int)
	for _, x := range xs {
		r := big.NewInt(x - xs[0])
		t.Add(t, r)
		q.Add(q, new(big.Int).Mul(r, r))
	}
	return q.Mul(n, q).Sub(q, new(big.Int).Mul(t, t))
}

func varDen(n int, kind int) *big.Int {
	nn := int64(n)
	if kind == 0 {
		return big.NewInt(nn * nn)
	}
	return big.NewInt(nn * (nn - 1))
}

func sumBig(xs []int64) *big.Int {
	t := new(big.Int)
	for _, x := range xs {
		t.Add(t, big.NewInt(x))
	}
	return t
}

// Count は件数。
func Count(values []string) (n int, err error) {
	n, err = countRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicCount, values)
	}
	return
}

// countRaw は Count の本体（エラーの文に「見る引数」を付ける前）。
func countRaw(values []string) (n int, err error) {
	defer bz.Catch(&err)
	xs, _ := bz.ParseDList(values, bz.NMax)
	return len(xs), nil
}

// Sum は合計（桁数は一覧の中でいちばん多いものにそろえる）。答えが 64 ビットに入らなければ !RANGE。
func Sum(values []string) (res string, err error) {
	res, err = sumRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicSum, values)
	}
	return
}

// sumRaw は Sum の本体（エラーの文に「見る引数」を付ける前）。
func sumRaw(values []string) (res string, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	return bz.FmtAnsBig(sumBig(xs), S), nil
}

func minmax(xs []int64) (lo, hi int64) {
	lo, hi = xs[0], xs[0]
	for _, x := range xs {
		if x < lo {
			lo = x
		}
		if x > hi {
			hi = x
		}
	}
	return
}

// Min は最小値。空なら (空文字, false, nil)。
func Min(values []string) (res string, ok bool, err error) {
	res, ok, err = minRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicMin, values)
	}
	return
}

// minRaw は Min の本体（エラーの文に「見る引数」を付ける前）。
func minRaw(values []string) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if len(xs) == 0 {
		return "", false, nil
	}
	lo, _ := minmax(xs)
	return bz.FmtDec(lo, S), true, nil
}

// Max は最大値。空なら (空文字, false, nil)。
func Max(values []string) (res string, ok bool, err error) {
	res, ok, err = maxRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicMax, values)
	}
	return
}

// maxRaw は Max の本体（エラーの文に「見る引数」を付ける前）。
func maxRaw(values []string) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if len(xs) == 0 {
		return "", false, nil
	}
	_, hi := minmax(xs)
	return bz.FmtDec(hi, S), true, nil
}

// Range は最大 − 最小。空なら (空文字, false, nil)。
func Range(values []string) (res string, ok bool, err error) {
	res, ok, err = rangeRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicRange, values)
	}
	return
}

// rangeRaw は Range の本体（エラーの文に「見る引数」を付ける前）。
func rangeRaw(values []string) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if len(xs) == 0 {
		return "", false, nil
	}
	lo, hi := minmax(xs)
	return bz.FmtDec(hi-lo, S), true, nil
}

// Mean は平均（小数点以下 digits 桁・端数処理 mode）。空なら (空文字, false, nil)。
func Mean(values []string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = meanRaw(values, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicMean, values, digits, mode)
	}
	return
}

// meanRaw は Mean の本体（エラーの文に「見る引数」を付ける前）。
func meanRaw(values []string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return "", false, nil
	}
	return bz.FmtDec(bz.ScaledDiv(sumBig(xs), big.NewInt(int64(len(xs))), S, d, m), d), true, nil
}

// Median は中央値。空なら (空文字, false, nil)。
func Median(values []string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = medianRaw(values, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicMedian, values, digits, mode)
	}
	return
}

// medianRaw は Median の本体（エラーの文に「見る引数」を付ける前）。
func medianRaw(values []string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return "", false, nil
	}
	ys := sortedCopy(xs)
	n := len(ys)
	if n%2 == 1 {
		return bz.FmtDec(bz.ScaledDiv(big.NewInt(ys[n/2]), big.NewInt(1), S, d, m), d), true, nil
	}
	s := new(big.Int).Add(big.NewInt(ys[n/2-1]), big.NewInt(ys[n/2]))
	return bz.FmtDec(bz.ScaledDiv(s, big.NewInt(2), S, d, m), d), true, nil
}

func modeCandidates(xs []int64) []int64 {
	cnt := modeCounts(xs)
	mx := 0
	for _, c := range cnt {
		if c > mx {
			mx = c
		}
	}
	if mx == 1 {
		return nil
	}
	var cands []int64
	for k, c := range cnt {
		if c == mx {
			cands = append(cands, k)
		}
	}
	sort.Slice(cands, func(i, j int) bool { return cands[i] < cands[j] })
	return cands
}

// Mode は最頻値（tie 0 は小さい方・1 は大きい方）。空・全部が 1 回なら (空文字, false, nil)。
func Mode(values []string, tie int) (res string, ok bool, err error) {
	res, ok, err = modeRaw(values, tie)
	if err != nil {
		err = comcodes.Look(err, lookBasicMode, values, tie)
	}
	return
}

// modeRaw は Mode の本体（エラーの文に「見る引数」を付ける前）。
func modeRaw(values []string, tie int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	t := needFlag(tie)
	if len(xs) == 0 {
		return "", false, nil
	}
	cands := modeCandidates(xs)
	if cands == nil {
		return "", false, nil
	}
	if t == 0 {
		return bz.FmtDec(cands[0], S), true, nil
	}
	return bz.FmtDec(cands[len(cands)-1], S), true, nil
}

// Modes は最頻値の一覧（昇順）。空・全部が 1 回なら (nil, false, nil)。
func Modes(values []string) (res []string, ok bool, err error) {
	res, ok, err = modesRaw(values)
	if err != nil {
		err = comcodes.Look(err, lookBasicModes, values)
	}
	return
}

// modesRaw は Modes の本体（エラーの文に「見る引数」を付ける前）。
func modesRaw(values []string) (res []string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	if len(xs) == 0 {
		return nil, false, nil
	}
	cands := modeCandidates(xs)
	if cands == nil {
		return nil, false, nil
	}
	out := make([]string, len(cands))
	for i, k := range cands {
		out[i] = bz.FmtDec(k, S)
	}
	return out, true, nil
}

// Quantile は分位（位置 p は 0〜1。方法 1〜9）。空なら (空文字, false, nil)。
func Quantile(values []string, p string, method, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = quantileRaw(values, p, method, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicQuantile, values, p, method, digits, mode)
	}
	return
}

// quantileRaw は Quantile の本体（エラーの文に「見る引数」を付ける前）。
func quantileRaw(values []string, p string, method, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	num, den := parseP(p)
	meth := needMethod(method)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return "", false, nil
	}
	n, dn := quantileRat(sortedCopy(xs), num, den, meth)
	return bz.FmtDec(bz.ScaledDiv(n, big.NewInt(dn), S, d, m), d), true, nil
}

// IQR は四分位範囲。空なら (空文字, false, nil)。
func IQR(values []string, method, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = iQRRaw(values, method, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicIqr, values, method, digits, mode)
	}
	return
}

// iQRRaw は IQR の本体（エラーの文に「見る引数」を付ける前）。
func iQRRaw(values []string, method, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	meth := needMethod(method)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) == 0 {
		return "", false, nil
	}
	ys := sortedCopy(xs)
	n1, d1 := quantileRat(ys, 1, 4, meth)
	n3, d3 := quantileRat(ys, 3, 4, meth)
	num := new(big.Int).Mul(n3, big.NewInt(d1))
	num.Sub(num, new(big.Int).Mul(n1, big.NewInt(d3)))
	return bz.FmtDec(bz.ScaledDiv(num, big.NewInt(d1*d3), S, d, m), d), true, nil
}

// Variance は分散（kind 0 は母分散・1 は不偏分散）。件数が足りなければ (空文字, false, nil)。
func Variance(values []string, kind, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = varianceRaw(values, kind, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicVariance, values, kind, digits, mode)
	}
	return
}

// varianceRaw は Variance の本体（エラーの文に「見る引数」を付ける前）。
func varianceRaw(values []string, kind, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	k := needFlag(kind)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	n := len(xs)
	if n == 0 || (k == 1 && n < 2) {
		return "", false, nil
	}
	return bz.FmtDec(bz.ScaledDiv(ss(xs), varDen(n, k), 2*S, d, m), d), true, nil
}

// Stddev は標準偏差。件数が足りなければ (空文字, false, nil)。
func Stddev(values []string, kind, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = stddevRaw(values, kind, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicStddev, values, kind, digits, mode)
	}
	return
}

// stddevRaw は Stddev の本体（エラーの文に「見る引数」を付ける前）。
func stddevRaw(values []string, kind, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, S := bz.ParseDList(values, bz.NMax)
	k := needFlag(kind)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	n := len(xs)
	if n == 0 || (k == 1 && n < 2) {
		return "", false, nil
	}
	den := varDen(n, k)
	den.Mul(den, bz.BigPow10(2*S))
	return bz.FmtDec(bz.SqrtRatioRound(ss(xs), den, d, m), d), true, nil
}

// Covariance は共分散。件数が足りなければ (空文字, false, nil)。
func Covariance(xsIn, ysIn []string, kind, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = covarianceRaw(xsIn, ysIn, kind, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicCovariance, xsIn, ysIn, kind, digits, mode)
	}
	return
}

// covarianceRaw は Covariance の本体（エラーの文に「見る引数」を付ける前）。
func covarianceRaw(xsIn, ysIn []string, kind, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, sx := bz.ParseDList(xsIn, bz.NMax)
	ys, sy := bz.ParseDList(ysIn, bz.NMax)
	k := needFlag(kind)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) != len(ys) {
		panic(bz.Invalid("件数が違います", CodeCountMismatch))
	}
	n := len(xs)
	if n == 0 || (k == 1 && n < 2) {
		return "", false, nil
	}
	tx, ty, q := new(big.Int), new(big.Int), new(big.Int)
	for i := range xs {
		rx, ry := big.NewInt(xs[i]-xs[0]), big.NewInt(ys[i]-ys[0])
		tx.Add(tx, rx)
		ty.Add(ty, ry)
		q.Add(q, new(big.Int).Mul(rx, ry))
	}
	q.Mul(q, big.NewInt(int64(n)))
	q.Sub(q, new(big.Int).Mul(tx, ty))
	return bz.FmtDec(bz.ScaledDiv(q, varDen(n, k), sx+sy, d, m), d), true, nil
}

// WeightedMean は加重平均。重みの合計が 0・空なら (空文字, false, nil)。
func WeightedMean(values, weights []string, digits, mode int) (res string, ok bool, err error) {
	res, ok, err = weightedMeanRaw(values, weights, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicWeightedMean, values, weights, digits, mode)
	}
	return
}

// weightedMeanRaw は WeightedMean の本体（エラーの文に「見る引数」を付ける前）。
func weightedMeanRaw(values, weights []string, digits, mode int) (res string, ok bool, err error) {
	defer bz.Catch(&err)
	xs, sx := bz.ParseDList(values, bz.NMax)
	ws, _ := bz.ParseDList(weights, bz.NMax)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if len(xs) != len(ws) {
		panic(bz.Invalid("件数が違います", CodeCountMismatch))
	}
	for _, w := range ws {
		if w < 0 {
			panic(bz.Invalid("重みが負です", CodeNegativeWeight))
		}
	}
	if len(xs) == 0 {
		return "", false, nil
	}
	num := new(big.Int)
	for i := range xs {
		num.Add(num, new(big.Int).Mul(big.NewInt(xs[i]), big.NewInt(ws[i])))
	}
	tw := sumBig(ws)
	if tw.Sign() == 0 {
		return "", false, nil
	}
	return bz.FmtDec(bz.ScaledDiv(num, tw, sx, d, m), d), true, nil
}

// Sqrt は平方根（小数点以下 digits 桁。浮動小数点を使わない）。
func Sqrt(value string, digits, mode int) (res string, err error) {
	res, err = sqrtRaw(value, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicSqrt, value, digits, mode)
	}
	return
}

// sqrtRaw は Sqrt の本体（エラーの文に「見る引数」を付ける前）。
func sqrtRaw(value string, digits, mode int) (res string, err error) {
	defer bz.Catch(&err)
	mm, s := bz.ParseDec(value)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if mm < 0 {
		panic(bz.Invalid("負の値の平方根です", bizcore.CodeNegativeSqrt))
	}
	return bz.FmtDec(bz.SqrtRatioRound(big.NewInt(mm), big.NewInt(bz.Pow10(s)), d, m), d), nil
}

// Round は端数処理（小数点以下 digits 桁）。
func Round(value string, digits, mode int) (res string, err error) {
	res, err = roundRaw(value, digits, mode)
	if err != nil {
		err = comcodes.Look(err, lookBasicRound, value, digits, mode)
	}
	return
}

// roundRaw は Round の本体（エラーの文に「見る引数」を付ける前）。
func roundRaw(value string, digits, mode int) (res string, err error) {
	defer bz.Catch(&err)
	mm, s := bz.ParseDec(value)
	d, m := bz.PDigits(digits), bz.PMode(mode)
	if d >= s {
		x := new(big.Int).Mul(big.NewInt(mm), big.NewInt(bz.Pow10(d-s)))
		return bz.FmtDec(bz.CkBig(x), d), nil
	}
	return bz.FmtDec(bz.RoundDiv(mm, bz.Pow10(s-d), m), d), nil
}
