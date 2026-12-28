package bizcore

import (
	"math/big"
	"strings"
)

// SplitDecimal は -?[0-9]+(\.[0-9]+)? の形（ASCII だけ）を 符号・整数部・小数部 に分ける。形の誤りは ok=false。
func SplitDecimal(s string) (neg bool, ip, fp string, ok bool) {
	body := s
	if strings.HasPrefix(body, "-") {
		neg = true
		body = body[1:]
	}
	if i := strings.IndexByte(body, '.'); i >= 0 {
		ip, fp = body[:i], body[i+1:]
		if !IsASCIIDigits(fp) {
			return false, "", "", false
		}
	} else {
		ip = body
	}
	if !IsASCIIDigits(ip) {
		return false, "", "", false
	}
	return neg, ip, fp, true
}

// ParseDecimalParts は小数の文字列 → (符号つきの整数, 小数点以下の桁数)。-1.50 → (-150, 2)。
// 形の誤りは !INVALID@where。
func ParseDecimalParts(s string, where *string) (*big.Int, int, error) {
	neg, ip, fp, ok := SplitDecimal(s)
	if !ok {
		return nil, 0, InvalidAt(where, "小数ではありません", CodeNotDecimal)
	}
	v, _ := new(big.Int).SetString(ip+fp, 10)
	if neg {
		v.Neg(v)
	}
	return v, len(fp), nil
}

// ParseDecimal は小数の文字列を 10^scale 倍の整数にする。形の誤り・負（allowNeg でないとき）・小数点以下が scale 桁を超える・
// 整数部（先頭の 0 を除く）が maxIntDigits 桁（0 以下なら見ない）を超えるときは !INVALID@where。
// 値が int64 に入らないときも !INVALID@where。
func ParseDecimal(s string, scale int, allowNeg bool, where *string, maxIntDigits int) (int64, error) {
	neg, ip, fp, ok := SplitDecimal(s)
	if !ok || (neg && !allowNeg) {
		return 0, InvalidAt(where, "小数ではありません", CodeNotDecimal)
	}
	if len(fp) > scale {
		return 0, InvalidAt(where, "小数点以下の桁が多すぎます", CodeTooManyDecimals)
	}
	if maxIntDigits > 0 && len(strings.TrimLeft(ip, "0")) > maxIntDigits {
		return 0, InvalidAt(where, "桁が多すぎます", CodeTooManyIntDigits)
	}
	v, _ := new(big.Int).SetString(ip+fp+strings.Repeat("0", scale-len(fp)), 10)
	if neg {
		v.Neg(v)
	}
	if !v.IsInt64() {
		return 0, InvalidAt(where, "桁が多すぎます", CodeTooManyIntDigits)
	}
	return v.Int64(), nil
}

// FormatDecimal は 10^scale 倍の整数 v を小数の文字列にする（FormatDecimal(-150, 2, false) → -1.50）。
// trim なら小数点以下の末尾の 0（と小数点）を省く。0 は符号を付けない。
func FormatDecimal(v int64, scale int, trim bool) string {
	return FormatDecimalBig(big.NewInt(v), scale, trim)
}

// FormatDecimalBig は FormatDecimal の多倍長版。
func FormatDecimalBig(v *big.Int, scale int, trim bool) string {
	neg := v.Sign() < 0
	a := new(big.Int).Abs(v)
	var s string
	if scale <= 0 {
		s = a.String()
	} else {
		ip, fp := new(big.Int).QuoRem(a, BigPow10(scale), new(big.Int))
		f := fp.String()
		f = strings.Repeat("0", scale-len(f)) + f
		if trim {
			f = strings.TrimRight(f, "0")
		}
		s = ip.String()
		if f != "" {
			s += "." + f
		}
	}
	if neg && a.Sign() != 0 {
		return "-" + s
	}
	return s
}
