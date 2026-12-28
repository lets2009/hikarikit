package allocate

import (
	"math/big"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	amountLimitI = int64(1000000000000000)    // 金額（円）の絶対値はこの値未満（既存の money と同じ）
	fixedLimitI  = int64(1000000000000000000) // 小数点以下の桁を持つ整数（固定小数）の絶対値はこの値未満
	listMax      = 1000                       // 一覧・表の行数の上限
)

var (
	amountLimit = big.NewInt(amountLimitI)
	fixedLimit  = big.NewInt(fixedLimitI)
)

func bi(v int64) *big.Int { return big.NewInt(v) }

func p10(k int) *big.Int { return bizcore.BigPow10(k) }

func mul(a, b *big.Int) *big.Int { return new(big.Int).Mul(a, b) }

func add(a, b *big.Int) *big.Int { return new(big.Int).Add(a, b) }

func sub(a, b *big.Int) *big.Int { return new(big.Int).Sub(a, b) }

func absB(a *big.Int) *big.Int { return new(big.Int).Abs(a) }

// checkEnum は列挙の番号（0〜n−1）。外は !INVALID。
func checkEnum(v, n int) {
	if v < 0 || v >= n {
		panic(bz.Invalid("番号が不正です", comcodes.CodeBadEnum))
	}
}

func checkLongs(xs []int64) {
	for _, x := range xs {
		bz.CheckLongArg(x)
	}
}

// needItems は一覧・表の件数の上限（1000）。超えたら !RANGE。
func needItems(n int) {
	if n > listMax {
		panic(bz.RangeErr("件数が多すぎます（1000 件まで）", bizcore.CodeTooManyItems))
	}
}

// parseDec は小数の文字列 → (符号つきの整数, 小数点以下の桁数)。形の誤りは !INVALID、桁数（先頭の 0 も数える）の上限超過は !RANGE。
func parseDec(s string, maxDigits, maxFrac int) (*big.Int, int) {
	v, frac := bz.Must2(bizcore.ParseDecimalParts(s, nil))
	digits := len(s)
	if strings.HasPrefix(s, "-") {
		digits--
	}
	if strings.Contains(s, ".") {
		digits--
	}
	if frac > maxFrac || digits > maxDigits {
		panic(bz.RangeErr("桁数が多すぎます", bizcore.CodeDecimalTooLong))
	}
	return v, frac
}

type dec struct {
	v *big.Int
	s int
}

func parseDecList(items []string, maxDigits, maxFrac int) []dec {
	needItems(len(items))
	out := make([]dec, len(items))
	for i, x := range items {
		out[i].v, out[i].s = parseDec(x, maxDigits, maxFrac)
	}
	return out
}

// amountOK は金額（円）の絶対値が 10^15 未満か。外は !RANGE。
func amountOK(a *big.Int) int64 {
	if absB(a).Cmp(amountLimit) >= 0 {
		panic(bz.RangeErr("金額が範囲の外です", CodeAmountOutOfRange))
	}
	return a.Int64()
}

// fmtDecChecked は整数 u を 10^scale で割った小数の文字列（|u| は 10^18 未満。外は !RANGE）。
func fmtDecChecked(u *big.Int, scale int) string {
	if absB(u).Cmp(fixedLimit) >= 0 {
		panic(bz.RangeErr("結果が範囲の外です", CodeResultOutOfRange))
	}
	return bz.FormatDecimalBig(u, scale, false)
}

func roundDiv(n, d *big.Int, mode int) *big.Int { return bz.BigRoundDiv(n, d, mode) }

func sumBig(xs []int64) *big.Int {
	s := new(big.Int)
	for _, x := range xs {
		s.Add(s, bi(x))
	}
	return s
}
