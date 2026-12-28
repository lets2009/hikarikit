package bizcore

import (
	"math"
	"math/big"
	"math/bits"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// 端数処理の番号（どのモジュールも同じ）。
const (
	RoundDown = 0 // 切り捨て（0 の方へ）
	HalfUp    = 1 // 四捨五入（半分は 0 から遠い方）
	RoundUp   = 2 // 切り上げ（0 から遠い方へ）
	HalfEven  = 3 // 銀行型（半分は偶数へ）
	HalfDown  = 4 // 五捨六入（半分は 0 に近い方）
)

// 整数の範囲。
const (
	Int64Max = math.MaxInt64
	Int32Max = math.MaxInt32
	Int32Min = math.MinInt32
)

// IsASCIIDigits は空でなく ASCII の 0〜9 だけか。
func IsASCIIDigits(s string) bool {
	if s == "" {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

// CheckI64 は |x| が 2^63−1 を超えたら !RANGE（−2^63 も使わない）。
func CheckI64(x int64) (int64, error) {
	if x == math.MinInt64 {
		return 0, RangeErr("64 ビットの整数に入りません", CodeInt64Overflow)
	}
	return x, nil
}

// CheckBig は x が ±(2^63−1) に入れば int64 にして返す。入らなければ !RANGE。
func CheckBig(x *big.Int) (int64, error) {
	if !x.IsInt64() || x.Int64() == math.MinInt64 {
		return 0, RangeErr("64 ビットの整数に入りません", CodeInt64Overflow)
	}
	return x.Int64(), nil
}

// CheckBigLimit は |x| が limit 以下なら int64 にして返す。外は !RANGE。
func CheckBigLimit(x *big.Int, limit int64) (int64, error) {
	v, err := CheckBig(x)
	if err != nil {
		return 0, err
	}
	if v > limit || v < -limit {
		return 0, RangeErr("答えが範囲に入りません", CodeAnswerOutOfRange)
	}
	return v, nil
}

// CheckRoundMode は端数処理の番号が 0〜3（allowHalfDown なら 0〜4）でなければ !INVALID。
func CheckRoundMode(mode int, allowHalfDown bool) error {
	max := 3
	if allowHalfDown {
		max = 4
	}
	if mode < 0 || mode > max {
		return Invalid("端数処理の番号が不正です", comcodes.CodeBadEnum)
	}
	return nil
}

func validMode(mode int) bool { return mode >= RoundDown && mode <= HalfDown }

// roundUp は商 q・余り r（0 < r < d）のとき、絶対値を 1 足すか。
func roundUp(q, r, d uint64, mode int) bool {
	switch mode {
	case RoundDown:
		return false
	case RoundUp:
		return true
	}
	other := d - r // 2r と d の比べ（2r のあふれを避ける）
	if r != other {
		return r > other
	}
	switch mode {
	case HalfUp:
		return true
	case HalfEven:
		return q%2 == 1
	}
	return false // HalfDown
}

// RoundDiv は n ÷ d（d > 0）を端数処理した整数。負の n は絶対値で処理して符号を戻す（0 を中心に対称）。
// 答えが int64 に入らないときは !RANGE。
func RoundDiv(n, d int64, mode int) (int64, error) {
	if d <= 0 {
		return 0, Invalid("割る数が 0 以下です", CodeBadDivisor)
	}
	if !validMode(mode) {
		return 0, Invalid("端数処理の番号が不正です", comcodes.CodeBadEnum)
	}
	a := absU(n)
	q, r := a/uint64(d), a%uint64(d)
	if r != 0 && roundUp(q, r, uint64(d), mode) {
		q++
	}
	return signed(q, n < 0)
}

func absU(n int64) uint64 {
	if n < 0 {
		return uint64(-(n + 1)) + 1
	}
	return uint64(n)
}

// signed は絶対値 v と符号から int64 にする（入らなければ !RANGE。−2^63 は使わない）。
func signed(v uint64, neg bool) (int64, error) {
	if v > math.MaxInt64 {
		return 0, RangeErr("答えが範囲に入りません", CodeAnswerOutOfRange)
	}
	if neg {
		return -int64(v), nil
	}
	return int64(v), nil
}

// MulDiv は a × b ÷ c（c > 0）を端数処理した整数。途中の積（最大で約 10^36）は 128 ビットで計算し、
// 答えが 64 ビット（±(2^63−1)）に入れば返す。入らなければ !RANGE。
func MulDiv(a, b, c int64, mode int) (int64, error) { return MulDivLimit(a, b, c, mode, Int64Max) }

// MulDivLimit は MulDiv で、答えの絶対値が limit を超えたら !RANGE。
func MulDivLimit(a, b, c int64, mode int, limit int64) (int64, error) {
	if c <= 0 {
		return 0, Invalid("割る数が 0 以下です", CodeBadDivisor)
	}
	if !validMode(mode) {
		return 0, Invalid("端数処理の番号が不正です", comcodes.CodeBadEnum)
	}
	hi, lo := bits.Mul64(absU(a), absU(b))
	if hi >= uint64(c) {
		return 0, RangeErr("答えが範囲に入りません", CodeAnswerOutOfRange) // 商が 64 ビットに入らない
	}
	q, r := bits.Div64(hi, lo, uint64(c))
	if r != 0 && roundUp(q, r, uint64(c), mode) {
		if q == math.MaxUint64 {
			return 0, RangeErr("答えが範囲に入りません", CodeAnswerOutOfRange)
		}
		q++
	}
	v, err := signed(q, (a < 0) != (b < 0))
	if err != nil {
		return 0, err
	}
	if v > limit || v < -limit {
		return 0, RangeErr("答えが範囲に入りません", CodeAnswerOutOfRange)
	}
	return v, nil
}

// BigRoundDiv は n ÷ d（d > 0）を端数処理した整数（多倍長）。負の n は 0 を中心に対称。
func BigRoundDiv(n, d *big.Int, mode int) (*big.Int, error) {
	if d.Sign() <= 0 {
		return nil, Invalid("割る数が 0 以下です", CodeBadDivisor)
	}
	if !validMode(mode) {
		return nil, Invalid("端数処理の番号が不正です", comcodes.CodeBadEnum)
	}
	a := new(big.Int).Abs(n)
	q, r := new(big.Int).QuoRem(a, d, new(big.Int))
	if r.Sign() != 0 {
		up := false
		switch mode {
		case RoundDown:
		case RoundUp:
			up = true
		default:
			c := r.Lsh(r, 1).Cmp(d)
			switch {
			case c != 0:
				up = c > 0
			case mode == HalfUp:
				up = true
			case mode == HalfEven:
				up = q.Bit(0) == 1
			}
		}
		if up {
			q.Add(q, big.NewInt(1))
		}
	}
	if n.Sign() < 0 {
		q.Neg(q)
	}
	return q, nil
}

// BigMulDiv は a × b ÷ c（c > 0）を端数処理した整数（多倍長。答えは確かめない）。
func BigMulDiv(a, b, c *big.Int, mode int) (*big.Int, error) {
	return BigRoundDiv(new(big.Int).Mul(a, b), c, mode)
}

// BigFloorDivMod は床の割り算（Python の divmod）。d > 0。
func BigFloorDivMod(n, d *big.Int) (q, m *big.Int) {
	return new(big.Int).DivMod(n, d, new(big.Int)) // Euclid（d > 0 なら床と同じ）
}

// ISqrt は n（0 以上）の平方根の整数部（浮動小数点を使わない）。
func ISqrt(n *big.Int) (*big.Int, error) {
	if n.Sign() < 0 {
		return nil, Invalid("負の数の平方根です", CodeNegativeSqrt)
	}
	return new(big.Int).Sqrt(n), nil
}

// FloorDiv は床の割り算（b > 0）。
func FloorDiv(a, b int64) int64 {
	q := a / b
	if a%b != 0 && a < 0 {
		q--
	}
	return q
}

// FloorMod は 0 以上 b 未満の余り（b > 0）。
func FloorMod(a, b int64) int64 { return a - FloorDiv(a, b)*b }

// Pow10 は 10^k（k は 0〜18）。外は !RANGE。
func Pow10(k int) (int64, error) {
	if k < 0 || k > 18 {
		return 0, RangeErr("桁が大きすぎます", CodeAnswerOutOfRange)
	}
	v := int64(1)
	for i := 0; i < k; i++ {
		v *= 10
	}
	return v, nil
}

// BigPow10 は 10^k（k は 0 以上）。
func BigPow10(k int) *big.Int { return new(big.Int).Exp(big.NewInt(10), big.NewInt(int64(k)), nil) }

// ParseASCIIInt は文字列の中の整数（spec・表の欄など）。形は -?[0-9]+（ASCII だけ。+・空白・全角は不可）で 18 桁まで。
// 形の誤り・18 桁を超える・lo 未満は !INVALID@where。hi を超えると !INVALID@where（rangeIsError なら !RANGE）。
// lo・hi は nil なら見ない。
func ParseASCIIInt(s string, lo, hi *int64, where *string, rangeIsError bool) (int64, error) {
	body := s
	if len(body) > 0 && body[0] == '-' {
		body = body[1:]
	}
	if !IsASCIIDigits(body) || len(body) > 18 {
		return 0, InvalidAt(where, "整数ではありません", CodeNotInteger)
	}
	var v int64
	for i := 0; i < len(body); i++ {
		v = v*10 + int64(body[i]-'0')
	}
	if s[0] == '-' {
		v = -v
	}
	if lo != nil && v < *lo {
		return 0, InvalidAt(where, "範囲の外です", CodeIntegerNotAllowed)
	}
	if hi != nil && v > *hi {
		if rangeIsError {
			return 0, RangeErr("範囲の外です", CodeIntegerTooLarge)
		}
		return 0, InvalidAt(where, "範囲の外です", CodeIntegerNotAllowed)
	}
	return v, nil
}

// I は int64 へのポインタ（ParseASCIIInt などの lo・hi・既定値に使う）。
func I(v int64) *int64 { return &v }
