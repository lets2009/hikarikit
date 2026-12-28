package bz

import (
	"math/big"

	"mileage-techno.com/hikarikit/bizcore"
)

// 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
// 手本は Python 版 python/hikarikit/bizcore/scaled.py。小数は「整数 ＋ 小数点以下の桁数」で持つ。

const (
	// NMax は一覧の長さ・表の行数の上限。
	NMax = 100000
	// DigTotal は小数 1 つの数字の個数の上限。
	DigTotal = 15
	// DigFrac は小数点以下の桁数の上限。
	DigFrac = 9
	// ScaledMax は共通の桁数にそろえた値の絶対値の上限（これ未満）。
	ScaledMax = int64(1000000000000000)
)

// Ck は答えの確かめ。|x| が 2^63−1 を超えたら !RANGE。
func Ck(x int64) int64 { return CheckI64(x) }

// CkBig は多倍長の答えの確かめ。|x| が 2^63−1 を超えたら !RANGE。
func CkBig(x *big.Int) int64 { return CheckBig(x) }

// parseDec は ParseDec の本体。code は 0 なら正常・1 なら形の誤り・2 なら桁の多すぎ。
func parseDec(s string) (m int64, sc int, code int) {
	neg, ip, fp, ok := bizcore.SplitDecimal(s)
	if !ok {
		return 0, 0, 1
	}
	if len(ip)+len(fp) > DigTotal || len(fp) > DigFrac {
		return 0, 0, 2
	}
	var v int64
	for _, c := range ip + fp {
		v = v*10 + int64(c-'0')
	}
	if neg {
		v = -v
	}
	return v, len(fp), 0
}

// ParseDec は小数の文字列 → (整数, 小数点以下の桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE。
func ParseDec(s string) (int64, int) {
	m, sc, code := parseDec(s)
	switch code {
	case 1:
		panic(Invalid("小数ではありません", bizcore.CodeNotDecimal))
	case 2:
		panic(RangeErr("小数の桁が多すぎます", bizcore.CodeDecimalTooLong))
	}
	return m, sc
}

// SDec は spec の小数 → (整数, 桁数)。形・桁数の誤りは !INVALID@名前。
func SDec(s Spec, name string) (m int64, sc int) {
	m, sc, code := parseDec(s[name])
	if code != 0 {
		panic(InvalidAt(name, "小数の指定が不正です", bizcore.CodeBadDecimalSpec))
	}
	return m, sc
}

// Rescale は桁数 sc の整数 m を桁数 S（S >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE。
func Rescale(m int64, sc, S int) int64 {
	x := m
	for i := sc; i < S; i++ {
		var ok bool
		x, ok = MulOK(x, 10)
		if !ok {
			panic(RangeErr("値が大きすぎます", bizcore.CodeValueTooLarge))
		}
	}
	if x >= ScaledMax || x <= -ScaledMax {
		panic(RangeErr("値が大きすぎます", bizcore.CodeValueTooLarge))
	}
	return x
}

// ParseDList は小数の文字列の一覧 → (共通の桁数にそろえた整数のリスト, S)。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE。
func ParseDList(items []string, nmax int) ([]int64, int) {
	if len(items) == 0 {
		return []int64{}, 0
	}
	ms := make([]int64, len(items))
	scs := make([]int, len(items))
	S := 0
	for i, p := range items {
		ms[i], scs[i] = ParseDec(p)
		if scs[i] > S {
			S = scs[i]
		}
	}
	if len(items) > nmax {
		panic(RangeErr("件数が多すぎます", bizcore.CodeTooManyItems))
	}
	out := make([]int64, len(items))
	for i := range ms {
		out[i] = Rescale(ms[i], scs[i], S)
	}
	return out, S
}

// Realign は桁数 S の整数のリストを桁数 S2（>= S）にそろえる。
func Realign(xs []int64, S, S2 int) []int64 {
	out := make([]int64, len(xs))
	for i, x := range xs {
		out[i] = Rescale(x, S, S2)
	}
	return out
}

// NeedList は一覧の件数を確かめる（nmax を超えたら !RANGE）。
func NeedList(n, nmax int) {
	if n > nmax {
		panic(RangeErr("件数が多すぎます", bizcore.CodeTooManyItems))
	}
}

// NeedRows は表の行数を確かめる（nmax を超えたら !RANGE）。
func NeedRows(n, nmax int) {
	if n > nmax {
		panic(RangeErr("行が多すぎます", bizcore.CodeTooManyRows))
	}
}

// FmtDecBig は (整数, 桁数) → 小数の文字列（桁数どおり。-0 は 0）。
func FmtDecBig(m *big.Int, sc int) string { return FormatDecimalBig(m, sc, false) }

// FmtDec は int64 版。
func FmtDec(m int64, sc int) string { return FormatDecimalBig(big.NewInt(m), sc, false) }

// FmtAns は答えの書き出し。|m| が 2^63−1 を超えたら !RANGE。
func FmtAns(m int64, sc int) string { return FmtDec(Ck(m), sc) }

// FmtAnsBig は多倍長版。
func FmtAnsBig(m *big.Int, sc int) string { return FmtDec(CkBig(m), sc) }

// PMode は端数処理の番号 0〜3（外は !INVALID）。
func PMode(mode int) int { return CheckRoundMode(mode) }

// PDigits は小数点以下の桁数 0〜9（外は !INVALID）。
func PDigits(d int) int {
	if d < 0 || d > DigFrac {
		panic(Invalid("桁数が 0〜9 ではありません", bizcore.CodeBadDigits))
	}
	return d
}

// PRange は lo〜hi の整数（外は !INVALID）。
func PRange(v, lo, hi int) int {
	if v < lo || v > hi {
		panic(Invalid("範囲の外です", bizcore.CodeIntegerNotAllowed))
	}
	return v
}

// DivRoundNock は num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）。
func DivRoundNock(num, den *big.Int, e, mode int) *big.Int {
	if e >= 0 {
		return BigRoundDiv(new(big.Int).Mul(num, BigPow10(e)), den, mode)
	}
	return BigRoundDiv(num, new(big.Int).Mul(den, BigPow10(-e)), mode)
}

// DivRound は num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE。
func DivRound(num, den *big.Int, e, mode int) int64 { return CkBig(DivRoundNock(num, den, e, mode)) }

// DivRound64 は DivRound の int64 版。
func DivRound64(num, den int64, e, mode int) int64 {
	return DivRound(big.NewInt(num), big.NewInt(den), e, mode)
}

// ScaledDiv は値 num ÷ (den × 10^sFrom)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する。
func ScaledDiv(num, den *big.Int, sFrom, d, mode int) int64 {
	return DivRound(num, den, d-sFrom, mode)
}

// SqrtRatioRound は sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。整数の平方根で正確に。
// 答えが 64 ビットに入らなければ !RANGE。
func SqrtRatioRound(W, D *big.Int, e, mode int) int64 {
	X := new(big.Int).Mul(W, BigPow10(2*e))
	r := Isqrt(new(big.Int).Quo(X, D))
	one := big.NewInt(1)
	if mode == 0 {
		return CkBig(r)
	}
	r2D := new(big.Int).Mul(new(big.Int).Mul(r, r), D)
	exact := r2D.Cmp(X) == 0
	if mode == 2 {
		if !exact {
			r.Add(r, one)
		}
		return CkBig(r)
	}
	lhs := new(big.Int).Lsh(X, 2)
	t := new(big.Int).Add(new(big.Int).Lsh(r, 1), one)
	rhs := new(big.Int).Mul(D, new(big.Int).Mul(t, t))
	c := lhs.Cmp(rhs)
	var up bool
	if mode == 1 {
		up = c >= 0
	} else {
		up = c > 0 || (c == 0 && r.Bit(0) == 1)
	}
	if up {
		r.Add(r, one)
	}
	return CkBig(r)
}

// Pow10 は 10^k（k は 0〜18。外は !RANGE）。
func Pow10(k int) int64 {
	if k < 0 || k > 18 {
		panic(RangeErr("桁が大きすぎます", bizcore.CodeAnswerOutOfRange))
	}
	v := int64(1)
	for i := 0; i < k; i++ {
		v *= 10
	}
	return v
}
