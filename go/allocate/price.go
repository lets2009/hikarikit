package allocate

import (
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// PriceLineTotal は単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
// rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。
func PriceLineTotal(unitPrice, quantity string, rounding int) (r int64, err error) {
	r, err = priceLineTotalRaw(unitPrice, quantity, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPriceLineTotal, unitPrice, quantity, rounding)
	}
	return
}

// priceLineTotalRaw は PriceLineTotal の本体（エラーの文に「見る引数」を付ける前）。
func priceLineTotalRaw(unitPrice, quantity string, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	p, sp := parseDec(unitPrice, 18, 9)
	q, sq := parseDec(quantity, 18, 9)
	return amountOK(roundDiv(mul(p, q), p10(sp+sq), rounding)), nil
}

// PriceApplyRate は金額 × 掛け率（%の小数。7 掛けは 70）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満。
func PriceApplyRate(amount int64, rate string, rounding int) (r int64, err error) {
	r, err = priceApplyRateRaw(amount, rate, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPriceApplyRate, amount, rate, rounding)
	}
	return
}

// priceApplyRateRaw は PriceApplyRate の本体（エラーの文に「見る引数」を付ける前）。
func priceApplyRateRaw(amount int64, rate string, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	bz.CheckLongArg(amount)
	rv, s := parseDec(rate, 18, 9)
	if rv.Sign() < 0 {
		panic(bz.Invalid("掛け率が負です", CodeNegativeValue))
	}
	amountOK(bi(amount))
	return amountOK(roundDiv(mul(bi(amount), rv), mul(bi(100), p10(s)), rounding)), nil
}

// PriceDiscount は値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
// kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID。
func PriceDiscount(amount int64, kind int, value string, rounding int) (r int64, err error) {
	r, err = priceDiscountRaw(amount, kind, value, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPriceDiscount, amount, kind, value, rounding)
	}
	return
}

// priceDiscountRaw は PriceDiscount の本体（エラーの文に「見る引数」を付ける前）。
func priceDiscountRaw(amount int64, kind int, value string, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(kind, 2)
	checkEnum(rounding, 4)
	bz.CheckLongArg(amount)
	v, s := parseDec(value, 18, 9)
	if amount < 0 || v.Sign() < 0 {
		panic(bz.Invalid("金額・値が負です", CodeNegativeValue))
	}
	var d interface{ Int64() int64 }
	var dv = bi(0)
	if kind == 0 {
		if v.Cmp(mul(bi(100), p10(s))) > 0 {
			panic(bz.Invalid("率が 100 を超えています", CodeDiscountRateOver100))
		}
		d = nil
	} else {
		if s != 0 || v.Cmp(bi(amount)) > 0 {
			panic(bz.Invalid("値引きの額が不正です", CodeDiscountAmountInvalid))
		}
		dv = v
		d = dv
	}
	amountOK(bi(amount))
	if d == nil {
		dv = roundDiv(mul(bi(amount), v), mul(bi(100), p10(s)), rounding)
	}
	return amount - dv.Int64(), nil
}

// PriceMarginToMarkup は利益率（%）→ 値入率（%）。値入率 = 利益率 ÷ (100 − 利益率) × 100。利益率 100 以上は !INVALID（負は可）。
// 結果は小数点以下 scale 桁（0〜9）の文字列。
func PriceMarginToMarkup(margin string, scale, rounding int) (r string, err error) {
	r, err = priceMarginToMarkupRaw(margin, scale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPriceMarginToMarkup, margin, scale, rounding)
	}
	return
}

// priceMarginToMarkupRaw は PriceMarginToMarkup の本体（エラーの文に「見る引数」を付ける前）。
func priceMarginToMarkupRaw(margin string, scale, rounding int) (r string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	m, s := parseDec(margin, 18, 9)
	hundred := mul(bi(100), p10(s))
	if scale < 0 || scale > 9 || m.Cmp(hundred) >= 0 {
		panic(bz.Invalid("桁数・利益率が不正です", CodeMarginInvalid))
	}
	num := mul(mul(bi(100), m), p10(scale))
	return fmtDecChecked(roundDiv(num, sub(hundred, m), rounding), scale), nil
}

// PriceMarkupToMargin は値入率（%）→ 利益率（%）。利益率 = 値入率 ÷ (100 + 値入率) × 100。値入率が −100 以下は !INVALID。
func PriceMarkupToMargin(markup string, scale, rounding int) (r string, err error) {
	r, err = priceMarkupToMarginRaw(markup, scale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPriceMarkupToMargin, markup, scale, rounding)
	}
	return
}

// priceMarkupToMarginRaw は PriceMarkupToMargin の本体（エラーの文に「見る引数」を付ける前）。
func priceMarkupToMarginRaw(markup string, scale, rounding int) (r string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	u, s := parseDec(markup, 18, 9)
	hundred := mul(bi(100), p10(s))
	den := add(hundred, u)
	if scale < 0 || scale > 9 || den.Sign() <= 0 {
		panic(bz.Invalid("桁数・値入率が不正です", CodeMarkupInvalid))
	}
	num := mul(mul(bi(100), u), p10(scale))
	return fmtDecChecked(roundDiv(num, den, rounding), scale), nil
}

// PricePriceFromCost は原価 → 売価。kind 0 利益率: 売価 = 原価 ÷ (1 − 率)（率 100 以上は !INVALID）。
// kind 1 値入率: 売価 = 原価 × (1 + 率)（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満。
func PricePriceFromCost(cost int64, kind int, percent string, rounding int) (r int64, err error) {
	r, err = pricePriceFromCostRaw(cost, kind, percent, rounding)
	if err != nil {
		err = comcodes.Look(err, lookPricePriceFromCost, cost, kind, percent, rounding)
	}
	return
}

// pricePriceFromCostRaw は PricePriceFromCost の本体（エラーの文に「見る引数」を付ける前）。
func pricePriceFromCostRaw(cost int64, kind int, percent string, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(kind, 2)
	checkEnum(rounding, 4)
	bz.CheckLongArg(cost)
	p, s := parseDec(percent, 18, 9)
	one := mul(bi(100), p10(s))
	if cost < 0 {
		panic(bz.Invalid("原価が負です", CodeNegativeValue))
	}
	if kind == 0 && p.Cmp(one) >= 0 {
		panic(bz.Invalid("利益率が 100 以上です", CodeMarginInvalid))
	}
	if kind == 1 && add(one, p).Sign() <= 0 {
		panic(bz.Invalid("値入率が −100 以下です", CodeMarkupInvalid))
	}
	amountOK(bi(cost))
	var v = bi(0)
	if kind == 0 {
		v = roundDiv(mul(bi(cost), one), sub(one, p), rounding)
	} else {
		v = roundDiv(mul(bi(cost), add(one, p)), one, rounding)
	}
	return amountOK(v), nil
}
