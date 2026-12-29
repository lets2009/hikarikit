// Package bz は、bizcore の部品を「失敗は panic で投げる」書き方で使うための薄い層と、小数の一覧の部品（Python 版 bizcore.scaled）。
//
// stats・ranking・aggregate・ratio・tree・bom・hiercode・report・公務員の給与の系統・社会保険・在庫・決済・通販・予約が使う。
// 公開の関数の入口で defer bz.Catch(&err) を置き、中では panic(bz.Invalid(...)) のように Python 版と同じ形で書ける。
// 手本は Python 版 python/hikarikit/bizcore/（scaled.py を含む）。浮動小数点は使わない。標準ライブラリだけ。
package bz

import (
	"errors"
	"math"
	"math/big"
	"runtime"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

// 端数処理の番号。
const (
	RoundDown = bizcore.RoundDown
	HalfUp    = bizcore.HalfUp
	RoundUp   = bizcore.RoundUp
	HalfEven  = bizcore.HalfEven
	HalfDown  = bizcore.HalfDown
)

// 整数の範囲と「なし」の印。
const (
	Int64Max = math.MaxInt64
	NoLo     = math.MinInt64 // 下限なし
	NoHi     = math.MaxInt64 // 上限なし
	// Required は SpecInt などの def に渡して「必須（無ければ !INVALID@名前）」を表す。
	Required = math.MinInt64
)

// Catch は defer bz.Catch(&err) の形で使い、panic した error を err に入れる。実行時の誤り（配列の範囲外など）は投げ直す。
func Catch(err *error) {
	if r := recover(); r != nil {
		if e, ok := r.(error); ok {
			var re runtime.Error
			if !errors.As(e, &re) {
				*err = e
				return
			}
		}
		panic(r)
	}
}

// Try は f を実行し、f が誤り（bizcore の誤り）で panic したらその誤りを返す（なければ nil）。実行時の誤りは投げ直す。
func Try(f func()) (err error) {
	defer Catch(&err)
	f()
	return nil
}

// Must は err があれば panic(err) する。
func Must[T any](v T, err error) T {
	if err != nil {
		panic(err)
	}
	return v
}

// Check は err があれば panic(err) する。
func Check(err error) {
	if err != nil {
		panic(err)
	}
}

// Must2 は 2 つの値を返す関数用。
func Must2[A, B any](a A, b B, err error) (A, B) {
	if err != nil {
		panic(err)
	}
	return a, b
}

// ---- エラー（panic(bz.Invalid(...)) の形で使う） ----

// RangeErr は範囲の外（場所なし）。code はエラー番号（省略できる）。
func RangeErr(msg string, code ...string) error { return bizcore.RangeErr(msg, code...) }

// Invalid は場所なしの !INVALID。code はエラー番号（省略できる）。
func Invalid(msg string, code ...string) error { return bizcore.Invalid(msg, code...) }

// InvalidAt は場所つきの !INVALID@where。code はエラー番号（省略できる）。
func InvalidAt(where, msg string, code ...string) error { return bizcore.InvalidW(where, msg, code...) }

// InvalidW は where が空文字なら場所なし。code はエラー番号（省略できる）。
func InvalidW(where, msg string, code ...string) error {
	if where == "" {
		return bizcore.Invalid(msg, code...)
	}
	return bizcore.InvalidW(where, msg, code...)
}

// ParseErr は !PARSE。code はエラー番号（省略できる）。
func ParseErr(msg string, code ...string) error { return bizcore.ParseErr(msg, code...) }

// ShapeErr は !PROTOCOL（表の列の数）。
func ShapeErr(msg string) error { return bizcore.ShapeErr(msg) }

// Kind は err が *bizcore.Error ならその種類の名前（"RANGE" など）、そうでなければ空文字。
func Kind(err error) string {
	if e, ok := bizcore.AsError(err); ok {
		return e.Kind.String()
	}
	return ""
}

// IsKind は err が *bizcore.Error で種類が kind か。
func IsKind(err error, kind string) bool { return Kind(err) == kind }

// ---- 整数・端数処理 ----

// CheckI64 は |x| が 2^63−1 を超えたら !RANGE。
func CheckI64(x int64) int64 { return Must(bizcore.CheckI64(x)) }

// CheckBig は |x| が 2^63−1 を超えたら !RANGE。
func CheckBig(x *big.Int) int64 { return Must(bizcore.CheckBig(x)) }

// BigFits は |x| が 2^63−1 以下か。
func BigFits(x *big.Int) bool { return x.IsInt64() && x.Int64() != math.MinInt64 }

// CheckBigLimit は |x| が limit を超えたら !RANGE。
func CheckBigLimit(x *big.Int, limit int64) int64 { return Must(bizcore.CheckBigLimit(x, limit)) }

// CheckLongArg は long の引数の −2^63 を !INVALID にする。
func CheckLongArg(x int64) int64 {
	if x == math.MinInt64 {
		panic(Invalid("64 ビットの最小値は受けません", comcodes.CodeInt64Min))
	}
	return x
}

// CheckRoundMode は端数処理の番号が 0〜3 でなければ !INVALID。
func CheckRoundMode(mode int) int {
	Check(bizcore.CheckRoundMode(mode, false))
	return mode
}

// CheckRoundMode4 は端数処理の番号が 0〜4 でなければ !INVALID。
func CheckRoundMode4(mode int) int {
	Check(bizcore.CheckRoundMode(mode, true))
	return mode
}

// RoundDiv は n ÷ d（d > 0）を端数処理した整数（負の n は 0 を中心に対称）。
func RoundDiv(n, d int64, mode int) int64 { return Must(bizcore.RoundDiv(n, d, mode)) }

// MulDiv は a × b ÷ c（c > 0）を端数処理した整数。答えが 64 ビットに入らなければ !RANGE。
func MulDiv(a, b, c int64, mode int) int64 { return Must(bizcore.MulDiv(a, b, c, mode)) }

// MulDivLimit は MulDiv で、答えの絶対値が limit を超えたら !RANGE。
func MulDivLimit(a, b, c int64, mode int, limit int64) int64 {
	return Must(bizcore.MulDivLimit(a, b, c, mode, limit))
}

// BigRoundDiv は多倍長の n ÷ d（d > 0）。
func BigRoundDiv(n, d *big.Int, mode int) *big.Int { return Must(bizcore.BigRoundDiv(n, d, mode)) }

// Isqrt は n（0 以上）の平方根の整数部。
func Isqrt(n *big.Int) *big.Int { return Must(bizcore.ISqrt(n)) }

// B は int64 の多倍長。
func B(x int64) *big.Int { return big.NewInt(x) }

// BigPow10 は 10^k の多倍長（k >= 0）。
func BigPow10(k int) *big.Int { return bizcore.BigPow10(k) }

// FloorDiv は床の割り算（b > 0）。
func FloorDiv(a, b int64) int64 { return bizcore.FloorDiv(a, b) }

// FloorMod は 0 以上 b 未満の余り（b > 0）。
func FloorMod(a, b int64) int64 { return bizcore.FloorMod(a, b) }

// MulOK は a × b が int64（−2^63 を除く）に入るか（入れば積）。
func MulOK(a, b int64) (int64, bool) {
	if a == 0 || b == 0 {
		return 0, true
	}
	p := a * b
	if p/b != a || (a == -1 && b == math.MinInt64) || (b == -1 && a == math.MinInt64) || p == math.MinInt64 {
		return 0, false
	}
	return p, true
}

// AddOK は a + b が int64（−2^63 を除く）に入るか。
func AddOK(a, b int64) (int64, bool) {
	s := a + b
	if ((a >= 0) == (b >= 0) && (s >= 0) != (a >= 0)) || s == math.MinInt64 {
		return 0, false
	}
	return s, true
}

func ptr(v int64) *int64 { return &v }

func limits(lo, hi int64) (*int64, *int64) {
	var l, h *int64
	if lo != NoLo {
		l = ptr(lo)
	}
	if hi != NoHi {
		h = ptr(hi)
	}
	return l, h
}

func wh(where string) *string {
	if where == "" {
		return nil
	}
	return &where
}

// ParseInt は文字列の中の整数（-?[0-9]+・18 桁まで）。誤り・範囲の外は !INVALID@where（where が空なら場所なし）。lo・hi は NoLo・NoHi で「なし」。
func ParseInt(s string, lo, hi int64, where string) int64 {
	l, h := limits(lo, hi)
	return Must(bizcore.ParseASCIIInt(s, l, h, wh(where), false))
}

// ParseDecimal は小数の文字列を 10^scale 倍の整数にする（maxIntDigits が 0 以下なら見ない）。
func ParseDecimal(s string, scale int, allowNeg bool, where string, maxIntDigits int) int64 {
	return Must(bizcore.ParseDecimal(s, scale, allowNeg, wh(where), maxIntDigits))
}

// ParseDecimalSat は、すぐあとで上限と比べる値の読み取り。負は受けない。int64 に入らない値は int64 の最大値にして返す
// （「桁が多すぎます」ではなく、呼ぶ側の範囲の外のエラーにするため。上限はどれも int64 の最大値より小さいこと）。
func ParseDecimalSat(s string, scale int, where string) int64 {
	if v := ParseDecimalBig(s, scale, where); v.IsInt64() {
		return v.Int64()
	}
	return math.MaxInt64
}

// ParseDecimalBig は ParseDecimal の多倍長版（int64 に入らなくても受ける。負の値は受けない・整数部の桁数は見ない）。
func ParseDecimalBig(s string, scale int, where string) *big.Int {
	neg, ip, fp, ok := bizcore.SplitDecimal(s)
	if !ok || neg {
		panic(InvalidW(where, "小数ではありません", bizcore.CodeNotDecimal))
	}
	if len(fp) > scale {
		panic(InvalidW(where, "小数点以下の桁が多すぎます", bizcore.CodeTooManyDecimals))
	}
	pad := make([]byte, scale-len(fp))
	for i := range pad {
		pad[i] = '0'
	}
	v, _ := new(big.Int).SetString(ip+fp+string(pad), 10)
	return v
}

// FormatDecimal は 10^scale 倍の整数を小数の文字列にする。
func FormatDecimal(v int64, scale int, trim bool) string {
	return bizcore.FormatDecimal(v, scale, trim)
}

// FormatDecimalBig は多倍長版。
func FormatDecimalBig(v *big.Int, scale int, trim bool) string {
	return bizcore.FormatDecimalBig(v, scale, trim)
}

// IsASCIIDigits は空でなく ASCII の 0〜9 だけか。
func IsASCIIDigits(s string) bool { return bizcore.IsASCIIDigits(s) }

// FullwidthASCIIToHalf は全角の英数字・記号と全角の空白だけを半角にする。
func FullwidthASCIIToHalf(s string) string { return bizcore.FullwidthASCIIToHalf(s) }

// ---- spec ----

// Spec は spec を読んだ結果。
type Spec = bizcore.Spec

// ParseSpec は spec を読む（書き方の誤りの場所は "spec"）。
func ParseSpec(text string, allowed, required []string) Spec {
	return Must(bizcore.ParseSpec(text, allowed, required))
}

// ParseSpecAt は書き方の誤りの場所を where にする。
func ParseSpecAt(text string, allowed, required []string, where string) Spec {
	return Must(bizcore.ParseSpecAt(text, allowed, required, where))
}

// SpecInt は spec の整数。無ければ def（Required なら !INVALID@名前）。誤りは !INVALID@名前。
func SpecInt(s Spec, name string, lo, hi, def int64) int64 {
	return specInt(s, name, lo, hi, def, false)
}

// SpecIntRE は SpecInt と同じだが、hi を超えたときだけ !RANGE。
func SpecIntRE(s Spec, name string, lo, hi, def int64) int64 {
	return specInt(s, name, lo, hi, def, true)
}

func specInt(s Spec, name string, lo, hi, def int64, re bool) int64 {
	l, h := limits(lo, hi)
	o := bizcore.IntOpt{Lo: l, Hi: h, RangeIsError: re}
	if def != Required {
		o.Default = ptr(def)
	}
	return Must(bizcore.SpecInt(s, name, o))
}

// SpecDecimal は spec の小数（10^scale 倍）。無ければ def（Required なら !INVALID@名前）。
func SpecDecimal(s Spec, name string, scale int, allowNeg bool, def int64, maxIntDigits int) int64 {
	var d *int64
	if def != Required {
		d = ptr(def)
	}
	return Must(bizcore.SpecDecimal(s, name, scale, allowNeg, d, maxIntDigits))
}

// ---- 表 ----

// NeedColumns は表の各行の列の数が ncols のどれかでなければ !PROTOCOL。
func NeedColumns(rows [][]string, ncols ...int) [][]string {
	Check(bizcore.NeedColumns(rows, ncols...))
	return rows
}

// NeedCount は一覧・表の件数が limit を超えたら !RANGE。
func NeedCount(n, limit int) { Check(bizcore.NeedCount(n, limit)) }

// Isqrt64 は n（0 以上）の平方根の整数部。
func Isqrt64(n int64) int64 { return Isqrt(big.NewInt(n)).Int64() }
