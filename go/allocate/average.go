package allocate

import (
	"math/big"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const qtyScale = 3 // 在庫の数量は小数点以下 3 桁まで

func qtyOf(cell string) *big.Int {
	q, s := parseDec(cell, 18, 9)
	if s > qtyScale {
		panic(bz.Invalid("数量は小数点以下 3 桁までです", CodeQtyTooManyDecimals))
	}
	q = mul(q, p10(qtyScale-s))
	if q.Sign() < 0 {
		panic(bz.Invalid("数量が負です", CodeNegativeValue))
	}
	return q
}

func amtOf(cell string) *big.Int {
	a, s := parseDec(cell, 18, 9)
	if s != 0 || a.Sign() < 0 {
		panic(bz.Invalid("金額は 0 以上の整数です", CodeAmountNotNonnegInteger))
	}
	return a
}

type stockRow struct {
	in   bool
	q, a *big.Int
}

// rowsOf は表の行 → [(種類, 数量×1000, 金額)]。形の誤りは !INVALID。
func rowsOf(rows [][]string, onlyIn bool) []stockRow {
	if len(rows) == 0 {
		panic(bz.Invalid("表が空です", CodeTableEmpty))
	}
	out := make([]stockRow, 0, len(rows))
	for _, r := range rows {
		switch {
		case len(r) == 3 && r[0] == "I":
			q, a := qtyOf(r[1]), amtOf(r[2])
			if q.Sign() <= 0 {
				panic(bz.Invalid("数量が 0 以下です", CodeQtyNotPositive))
			}
			out = append(out, stockRow{true, q, a})
		case len(r) == 2 && r[0] == "O" && !onlyIn:
			q := qtyOf(r[1])
			if q.Sign() <= 0 {
				panic(bz.Invalid("数量が 0 以下です", CodeQtyNotPositive))
			}
			out = append(out, stockRow{false, q, bi(0)})
		default:
			panic(bz.Invalid("受払の行の形が不正です", CodeBadLedgerRow))
		}
	}
	return out
}

// unitPrice は呼ぶ側で q > 0（受入の数量は 1 以上なので在庫数量も 1 以上）。
func unitPrice(a, q *big.Int, ps, mode int) *big.Int {
	return roundDiv(mul(a, p10(ps+qtyScale)), q, mode)
}

func payOut(qOut, qAll, aAll, price *big.Int, ps, mode int) *big.Int {
	if qOut.Cmp(qAll) == 0 {
		return aAll
	}
	v := roundDiv(mul(qOut, price), p10(ps+qtyScale), mode)
	if aAll.Cmp(v) < 0 {
		return aAll
	}
	return v
}

// AverageWeighted は Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
// 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）。
func AverageWeighted(prices, quantities []string, scale, rounding int) (r string, err error) {
	r, err = averageWeightedRaw(prices, quantities, scale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookAverageWeighted, prices, quantities, scale, rounding)
	}
	return
}

// averageWeightedRaw は AverageWeighted の本体（エラーの文に「見る引数」を付ける前）。
func averageWeightedRaw(prices, quantities []string, scale, rounding int) (r string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	pr := parseDecList(prices, 12, 6)
	qs := parseDecList(quantities, 12, 6)
	if len(pr) == 0 || len(pr) != len(qs) || scale < 0 || scale > 6 {
		panic(bz.Invalid("件数・桁数が不正です", CodeWeightedArgsInvalid))
	}
	for _, x := range pr {
		if x.v.Sign() < 0 {
			panic(bz.Invalid("負の単価・数量です", CodeNegativeValue))
		}
	}
	for _, x := range qs {
		if x.v.Sign() < 0 {
			panic(bz.Invalid("負の単価・数量です", CodeNegativeValue))
		}
	}
	sp, sq := 0, 0
	for _, x := range pr {
		if x.s > sp {
			sp = x.s
		}
	}
	for _, x := range qs {
		if x.s > sq {
			sq = x.s
		}
	}
	sumQ, num := new(big.Int), new(big.Int)
	for i := range pr {
		P := mul(pr[i].v, p10(sp-pr[i].s))
		Q := mul(qs[i].v, p10(sq-qs[i].s))
		sumQ.Add(sumQ, Q)
		num.Add(num, mul(P, Q))
	}
	if sumQ.Sign() == 0 {
		panic(bz.Invalid("数量の合計が 0 です", CodeQtyTotalZero))
	}
	return fmtDecChecked(roundDiv(mul(num, p10(scale)), mul(sumQ, p10(sp)), rounding), scale), nil
}

// AverageMoving は移動平均法の在庫の推移。rows は ["I", 数量, 受入金額]（受入）と ["O", 数量]（払出）の表。
// 結果の各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE。
func AverageMoving(rows [][]string, priceScale, rounding int) (r [][]string, err error) {
	r, err = averageMovingRaw(rows, priceScale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookAverageMoving, rows, priceScale, rounding)
	}
	return
}

// averageMovingRaw は AverageMoving の本体（エラーの文に「見る引数」を付ける前）。
func averageMovingRaw(rows [][]string, priceScale, rounding int) (r [][]string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	needItems(len(rows))
	ps := priceScale
	if ps < 0 || ps > 6 {
		panic(bz.Invalid("平均単価の桁数が不正です", CodePriceScaleOutOfRange))
	}
	rs := rowsOf(rows, false)
	Q, A, price := bi(0), bi(0), bi(0)
	out := [][]string{}
	for _, x := range rs {
		pay := bi(0)
		if x.in {
			Q = add(Q, x.q)
			A = add(A, x.a)
			price = unitPrice(A, Q, ps, rounding)
		} else {
			if x.q.Cmp(Q) > 0 {
				panic(bz.Invalid("在庫より多い払出です", CodeIssueMoreThanStock))
			}
			pay = payOut(x.q, Q, A, price, ps, rounding)
			Q = sub(Q, x.q)
			A = sub(A, pay)
			if Q.Sign() == 0 {
				price = bi(0)
			}
		}
		if Q.Cmp(amountLimit) >= 0 || A.Cmp(amountLimit) >= 0 || price.Cmp(fixedLimit) >= 0 {
			panic(bz.RangeErr("在庫が範囲の外です", CodeStockOutOfRange))
		}
		out = append(out, []string{bz.FormatDecimalBig(Q, qtyScale, false), A.String(), bz.FormatDecimalBig(price, ps, false), pay.String()})
	}
	return out, nil
}

// AverageTotal は総平均法。rows は ["I", 数量, 金額] の表（期首の繰越も I）。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）。
func AverageTotal(rows [][]string, issueQty string, priceScale, rounding int) (r []string, err error) {
	r, err = averageTotalRaw(rows, issueQty, priceScale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookAverageTotal, rows, issueQty, priceScale, rounding)
	}
	return
}

// averageTotalRaw は AverageTotal の本体（エラーの文に「見る引数」を付ける前）。
func averageTotalRaw(rows [][]string, issueQty string, priceScale, rounding int) (r []string, err error) {
	defer bz.Catch(&err)
	checkEnum(rounding, 4)
	needItems(len(rows))
	iq, isc := parseDec(issueQty, 18, 9)
	ps := priceScale
	if ps < 0 || ps > 6 {
		panic(bz.Invalid("平均単価の桁数が不正です", CodePriceScaleOutOfRange))
	}
	rs := rowsOf(rows, true)
	if isc > qtyScale || iq.Sign() < 0 {
		panic(bz.Invalid("払出数量が不正です", CodeIssueQtyInvalid))
	}
	iq = mul(iq, p10(qtyScale-isc))
	Q, A := new(big.Int), new(big.Int)
	for _, x := range rs {
		Q.Add(Q, x.q)
		A.Add(A, x.a)
	}
	if iq.Cmp(Q) > 0 {
		panic(bz.Invalid("払出数量が在庫より多いです", CodeIssueMoreThanStock))
	}
	if Q.Cmp(amountLimit) >= 0 || A.Cmp(amountLimit) >= 0 {
		panic(bz.RangeErr("在庫が範囲の外です", CodeStockOutOfRange))
	}
	price := unitPrice(A, Q, ps, rounding)
	pay := bi(0)
	if iq.Sign() > 0 {
		pay = payOut(iq, Q, A, price, ps, rounding)
	}
	return []string{fmtDecChecked(price, ps), pay.String(), bz.FormatDecimalBig(sub(Q, iq), qtyScale, false), sub(A, pay).String()}, nil
}
