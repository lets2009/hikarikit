package money

import (
	"math"
	"sort"
	"strconv"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Limit は扱う金額の絶対値の上限（この値未満）。1,000 兆円。
const Limit int64 = 1_000_000_000_000_000

// Round は numerator / denominator を端数処理して整数にする（denominator は正）。
func Round(numerator, denominator int64, mode Rounding) (int64, error) {
	r0, err := roundRaw(numerator, denominator, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxRound, numerator, denominator, mode)
	}
	return r0, err
}

// roundRaw は Round の本体（エラーの文に「見る引数」を付ける前）。
func roundRaw(numerator, denominator int64, mode Rounding) (int64, error) {
	if denominator <= 0 {
		return 0, invalid("割る数は正にしてください", CodeDenominatorNotPositive)
	}
	if numerator == math.MinInt64 {
		return 0, invalid("範囲外です", comcodes.CodeInt64Min)
	}
	a := numerator
	if a < 0 {
		a = -a
	}
	q := a / denominator
	r := a % denominator
	var up bool
	switch mode {
	case Down:
		up = false
	case Up:
		up = r > 0
	case HalfUp:
		up = r >= denominator-r // 2r >= d（桁あふれしない書き方）
	case HalfEven:
		up = r > denominator-r || (r == denominator-r && q%2 == 1)
	default:
		return 0, invalid("端数処理の指定が不正です: "+strconv.Itoa(int(mode)), comcodes.CodeBadEnum)
	}
	v := q
	if up {
		v++
	}
	if numerator < 0 {
		return -v, nil
	}
	return v, nil
}

// TaxOfNet は税抜金額の消費税（外税）。税込は net ＋ 戻り値。
func TaxOfNet(net int64, rate int, mode Rounding) (int64, error) {
	r0, err := taxOfNetRaw(net, rate, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxTaxOfNet, net, rate, mode)
	}
	return r0, err
}

// taxOfNetRaw は TaxOfNet の本体（エラーの文に「見る引数」を付ける前）。
func taxOfNetRaw(net int64, rate int, mode Rounding) (int64, error) {
	if err := checkAmount(net); err != nil {
		return 0, err
	}
	if err := checkRate(rate); err != nil {
		return 0, err
	}
	return Round(net*int64(rate), 100, mode)
}

// GrossOfNet は税抜 → 税込。
func GrossOfNet(net int64, rate int, mode Rounding) (int64, error) {
	r0, err := grossOfNetRaw(net, rate, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxGrossOfNet, net, rate, mode)
	}
	return r0, err
}

// grossOfNetRaw は GrossOfNet の本体（エラーの文に「見る引数」を付ける前）。
func grossOfNetRaw(net int64, rate int, mode Rounding) (int64, error) {
	t, err := TaxOfNet(net, rate, mode)
	if err != nil {
		return 0, err
	}
	return net + t, nil
}

// TaxInGross は税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値。
func TaxInGross(gross int64, rate int, mode Rounding) (int64, error) {
	r0, err := taxInGrossRaw(gross, rate, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxTaxInGross, gross, rate, mode)
	}
	return r0, err
}

// taxInGrossRaw は TaxInGross の本体（エラーの文に「見る引数」を付ける前）。
func taxInGrossRaw(gross int64, rate int, mode Rounding) (int64, error) {
	if err := checkAmount(gross); err != nil {
		return 0, err
	}
	if err := checkRate(rate); err != nil {
		return 0, err
	}
	return Round(gross*int64(rate), int64(100+rate), mode)
}

// NetOfGross は税込 → 税抜。
func NetOfGross(gross int64, rate int, mode Rounding) (int64, error) {
	r0, err := netOfGrossRaw(gross, rate, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxNetOfGross, gross, rate, mode)
	}
	return r0, err
}

// netOfGrossRaw は NetOfGross の本体（エラーの文に「見る引数」を付ける前）。
func netOfGrossRaw(gross int64, rate int, mode Rounding) (int64, error) {
	t, err := TaxInGross(gross, rate, mode)
	if err != nil {
		return 0, err
	}
	return gross - t, nil
}

// Line はインボイスの明細 1 行（税率と金額）。
type Line struct {
	Rate   int
	Amount int64
}

// RateTotal は税率ごとの合計。
type RateTotal struct {
	Rate  int   // 税率（%）
	Net   int64 // 税抜の合計
	Tax   int64 // 消費税
	Gross int64 // 税込の合計
}

// Invoice はインボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
// inclusive が true なら明細の金額は税込、false なら税抜。戻り値は税率の大きい順（10% → 8% → …）。
func Invoice(lines []Line, inclusive bool, mode Rounding) ([]RateTotal, error) {
	r0, err := invoiceRaw(lines, inclusive, mode)
	if err != nil {
		err = comcodes.Look(err, lookTaxInvoice, lines, inclusive, mode)
	}
	return r0, err
}

// invoiceRaw は Invoice の本体（エラーの文に「見る引数」を付ける前）。
func invoiceRaw(lines []Line, inclusive bool, mode Rounding) ([]RateTotal, error) {
	totals := map[int]int64{}
	for _, l := range lines {
		if err := checkAmount(l.Amount); err != nil {
			return nil, err
		}
		if err := checkRate(l.Rate); err != nil {
			return nil, err
		}
		totals[l.Rate] += l.Amount // 1 行 1,000 兆円未満なので 9,000 行まではあふれない
	}
	rates := make([]int, 0, len(totals))
	for r := range totals {
		rates = append(rates, r)
	}
	sort.Sort(sort.Reverse(sort.IntSlice(rates)))
	out := make([]RateTotal, 0, len(rates))
	for _, rate := range rates {
		t := totals[rate]
		if inclusive {
			tax, err := TaxInGross(t, rate, mode)
			if err != nil {
				return nil, err
			}
			out = append(out, RateTotal{rate, t - tax, tax, t})
		} else {
			tax, err := TaxOfNet(t, rate, mode)
			if err != nil {
				return nil, err
			}
			out = append(out, RateTotal{rate, t, tax, t + tax})
		}
	}
	return out, nil
}

func checkAmount(a int64) error {
	if a <= -Limit || a >= Limit {
		return invalid("金額が範囲外です（絶対値 1,000 兆円未満）", CodeAmountOutOfRange)
	}
	return nil
}

func checkRate(rate int) error {
	if rate < 0 || rate > 100 {
		return invalid("税率が範囲外です（0〜100）", CodeRateOutOfRange)
	}
	return nil
}
