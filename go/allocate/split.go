package allocate

import (
	"math/big"
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
	"mileage-techno.com/hikarikit/money"
)

const remainderModes = 4 // 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整

// splitAbs は total（0 以上）を重み w（0 以上・合計は正）で配る。
func splitAbs(total int64, w []int64, mode int) []int64 {
	s := int64(0)
	for _, x := range w {
		s += x
	}
	n := len(w)
	var pos []int
	for i := 0; i < n; i++ {
		if w[i] > 0 {
			pos = append(pos, i)
		}
	}
	shares := make([]int64, n)
	if mode == 3 {
		sum := int64(0)
		for i, x := range w {
			shares[i] = bz.MulDiv(total, x, s, 1)
			sum += shares[i]
		}
		shares[pos[len(pos)-1]] += total - sum
		if shares[pos[len(pos)-1]] < 0 {
			panic(bz.RangeErr("調整した値が負になります", CodeAdjustedNegative))
		}
		return shares
	}
	rems := make([]*big.Int, n)
	sum := int64(0)
	for i, x := range w {
		t := mul(bi(total), bi(x))
		q, r := new(big.Int).QuoRem(t, bi(s), new(big.Int))
		shares[i] = q.Int64()
		rems[i] = r
		sum += shares[i]
	}
	rem := total - sum
	switch mode {
	case 0:
		order := append([]int(nil), pos...)
		sort.SliceStable(order, func(a, b int) bool {
			c := rems[order[a]].Cmp(rems[order[b]])
			if c != 0 {
				return c > 0
			}
			return order[a] < order[b]
		})
		for k := int64(0); k < rem && k < int64(len(order)); k++ {
			shares[order[k]]++
		}
	case 1:
		shares[pos[0]] += rem
	default:
		shares[pos[len(pos)-1]] += rem
	}
	return shares
}

func byRatio(total int64, weights []int64, mode int) []int64 {
	checkEnum(mode, remainderModes)
	sumW := sumBig(weights)
	neg := false
	for _, x := range weights {
		if x < 0 {
			neg = true
		}
	}
	if len(weights) == 0 || neg || sumW.Sign() == 0 {
		panic(bz.Invalid("重みが不正です", CodeWeightsInvalid))
	}
	amountOK(bi(total))
	if sumW.Cmp(amountLimit) >= 0 {
		panic(bz.RangeErr("重みの合計が範囲の外です", CodeSumOutOfRange))
	}
	a := total
	if a < 0 {
		a = -a
	}
	sh := splitAbs(a, weights, mode)
	if total < 0 {
		for i := range sh {
			sh[i] = -sh[i]
		}
	}
	return sh
}

// SplitByRatio は total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
// remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
// 重みが空・負・合計 0 は !INVALID。|total| ≥ 10^15・重みの合計 ≥ 10^15・要素 1000 超は !RANGE（3 は調整が負になっても !RANGE）。
func SplitByRatio(total int64, weights []int64, remainder int) (r []int64, err error) {
	r, err = splitByRatioRaw(total, weights, remainder)
	if err != nil {
		err = comcodes.Look(err, lookSplitByRatio, total, weights, remainder)
	}
	return
}

// splitByRatioRaw は SplitByRatio の本体（エラーの文に「見る引数」を付ける前）。
func splitByRatioRaw(total int64, weights []int64, remainder int) (r []int64, err error) {
	defer bz.Catch(&err)
	checkEnum(remainder, remainderModes)
	checkLongs([]int64{total})
	checkLongs(weights)
	needItems(len(weights))
	return byRatio(total, weights, remainder), nil
}

// SplitEqual は total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
// n < 1 は !INVALID、n > 1000・|total| ≥ 10^15 は !RANGE。負の total は符号を戻す。
func SplitEqual(total int64, n, remainder int) (r []int64, err error) {
	r, err = splitEqualRaw(total, n, remainder)
	if err != nil {
		err = comcodes.Look(err, lookSplitEqual, total, n, remainder)
	}
	return
}

// splitEqualRaw は SplitEqual の本体（エラーの文に「見る引数」を付ける前）。
func splitEqualRaw(total int64, n, remainder int) (r []int64, err error) {
	defer bz.Catch(&err)
	checkEnum(remainder, 4)
	checkLongs([]int64{total})
	if n < 1 {
		panic(bz.Invalid("人数が 1 未満です", CodePeopleLessThan1))
	}
	amountOK(bi(total))
	if n > 1000 {
		panic(bz.RangeErr("人数が多すぎます", CodePeopleTooMany))
	}
	a := total
	if a < 0 {
		a = -a
	}
	q, rm := a/int64(n), int(a%int64(n))
	out := make([]int64, n)
	for i := range out {
		out[i] = q
	}
	switch remainder {
	case 0:
		for i := 0; i < rm; i++ {
			out[i]++
		}
	case 1:
		for i := 0; i < rm; i++ {
			out[n-1-i]++
		}
	case 2:
		out[0] += int64(rm)
	default:
		out[n-1] += int64(rm)
	}
	if total < 0 {
		for i := range out {
			out[i] = -out[i]
		}
	}
	return out, nil
}

// SplitDiscountShares は明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
// amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
// 範囲の上限（10^15 など）は見ない（呼び出し側の関数が決める。tsuhan が使う内部 API）。
func SplitDiscountShares(amounts []int64, discount int64, remainder int) (r []int64, err error) {
	defer bz.Catch(&err)
	checkEnum(remainder, remainderModes)
	checkLongs(amounts)
	checkLongs([]int64{discount})
	neg := false
	for _, x := range amounts {
		if x < 0 {
			neg = true
		}
	}
	if len(amounts) == 0 || neg || discount < 0 || bi(discount).Cmp(sumBig(amounts)) > 0 {
		panic(bz.Invalid("明細・値引きが不正です", CodeLinesDiscountInvalid))
	}
	return discountShares(amounts, discount, remainder), nil
}

// SplitDiscount は明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す。
// 明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID。値引き 0 はそのまま返す。
// 値引き ≥ 10^15・明細の合計 ≥ 10^15・明細 1000 超は !RANGE。
func SplitDiscount(amounts []int64, discount int64, remainder int) (r []int64, err error) {
	r, err = splitDiscountRaw(amounts, discount, remainder)
	if err != nil {
		err = comcodes.Look(err, lookSplitDiscount, amounts, discount, remainder)
	}
	return
}

// splitDiscountRaw は SplitDiscount の本体（エラーの文に「見る引数」を付ける前）。
func splitDiscountRaw(amounts []int64, discount int64, remainder int) (r []int64, err error) {
	defer bz.Catch(&err)
	checkEnum(remainder, remainderModes)
	checkLongs(amounts)
	checkLongs([]int64{discount})
	needItems(len(amounts))
	neg := false
	for _, x := range amounts {
		if x < 0 {
			neg = true
		}
	}
	total := sumBig(amounts)
	if len(amounts) == 0 || neg || discount < 0 || bi(discount).Cmp(total) > 0 {
		panic(bz.Invalid("明細・値引きが不正です", CodeLinesDiscountInvalid))
	}
	if discount == 0 {
		return append([]int64(nil), amounts...), nil
	}
	amountOK(bi(discount))
	if total.Cmp(amountLimit) >= 0 {
		panic(bz.RangeErr("明細の合計が範囲の外です", CodeSumOutOfRange))
	}
	sh := discountShares(amounts, discount, remainder)
	out := make([]int64, len(amounts))
	for i := range amounts {
		out[i] = amounts[i] - sh[i]
	}
	return out, nil
}

// SplitTaxToLines は税抜の合計に 1 回だけ消費税を計算し（money の TaxOfNet）、その税を明細の税抜金額の比で配る。
// 行は [税抜, 消費税, 税込]（文字列）。税率 0〜100 以外・明細が空・負の金額は !INVALID、合計 ≥ 10^15 は !RANGE。合計 0 なら全行 0。
func SplitTaxToLines(nets []int64, rate, rounding, remainder int) (r [][]string, err error) {
	r, err = splitTaxToLinesRaw(nets, rate, rounding, remainder)
	if err != nil {
		err = comcodes.Look(err, lookSplitTaxToLines, nets, rate, rounding, remainder)
	}
	return
}

// splitTaxToLinesRaw は SplitTaxToLines の本体（エラーの文に「見る引数」を付ける前）。
func splitTaxToLinesRaw(nets []int64, rate, rounding, remainder int) (r [][]string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	checkEnum(remainder, remainderModes)
	checkLongs(nets)
	needItems(len(nets))
	neg := false
	for _, x := range nets {
		if x < 0 {
			neg = true
		}
	}
	if len(nets) == 0 || neg || rate < 0 || rate > 100 {
		panic(bz.Invalid("明細・税率が不正です", CodeLinesTaxInvalid))
	}
	total := sumBig(nets)
	amountOK(total)
	mode := bz.Must(money.RoundingOfCode(rounding))
	tax := bz.Must(money.TaxOfNet(total.Int64(), rate, mode))
	var sh []int64
	if total.Sign() > 0 {
		sh = byRatio(tax, nets, remainder)
	} else {
		sh = make([]int64, len(nets))
	}
	out := make([][]string, len(nets))
	for i, n := range nets {
		out[i] = []string{strconv.FormatInt(n, 10), strconv.FormatInt(sh[i], 10), strconv.FormatInt(n+sh[i], 10)}
	}
	return out, nil
}

func discountShares(amounts []int64, disc int64, mode int) []int64 {
	n := len(amounts)
	total := sumBig(amounts)
	sh := make([]int64, n)
	if disc == 0 || total.Sign() == 0 {
		return sh
	}
	D := bi(disc)
	if mode == 3 {
		sum := new(big.Int)
		for i, a := range amounts {
			v := roundDiv(mul(D, bi(a)), total, 1)
			sh[i] = v.Int64()
			sum.Add(sum, v)
		}
		carry := sub(D, sum)
		for i := n - 1; i >= 0; i-- { // 合計との差を最後の行から。入りきらない分は前の行へ順に回す
			v := add(bi(sh[i]), carry)
			c := v
			if c.Sign() < 0 {
				c = bi(0)
			}
			if c.Cmp(bi(amounts[i])) > 0 {
				c = bi(amounts[i])
			}
			sh[i] = c.Int64()
			carry = sub(v, c)
		}
		return sh
	}
	rems := make([]*big.Int, n)
	sum := new(big.Int)
	for i, a := range amounts {
		q, r := new(big.Int).QuoRem(mul(D, bi(a)), total, new(big.Int))
		sh[i] = q.Int64()
		rems[i] = r
		sum.Add(sum, q)
	}
	remB := sub(D, sum)
	if mode == 0 {
		var order []int
		for i := 0; i < n; i++ {
			if amounts[i] > 0 {
				order = append(order, i)
			}
		}
		sort.SliceStable(order, func(a, b int) bool {
			c := rems[order[a]].Cmp(rems[order[b]])
			if c != 0 {
				return c > 0
			}
			return order[a] < order[b]
		})
		rem := remB.Int64()
		for k := int64(0); k < rem && k < int64(len(order)); k++ {
			sh[order[k]]++
		}
		return sh
	}
	rem := remB.Int64()
	idx := make([]int, n)
	for i := range idx {
		if mode == 1 {
			idx[i] = i
		} else {
			idx[i] = n - 1 - i
		}
	}
	for _, i := range idx {
		take := amounts[i] - sh[i]
		if rem < take {
			take = rem
		}
		sh[i] += take
		rem -= take
	}
	return sh
}
