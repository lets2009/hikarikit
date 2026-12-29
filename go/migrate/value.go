package migrate

import (
	"math/big"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

func needMode4(m int) {
	if m < 0 || m > 3 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
}

// ValueIsBlank は空のゆれ（空・NULL・-・n/a など）かどうか調べる。
func ValueIsBlank(t string) (r bool, err error) {
	defer bz.Catch(&err)
	return IsBlank(t), nil
}

// ValueParseBool は真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれは nil。
func ValueParseBool(t string) (r *bool, err error) {
	r, err = valueParseBoolRaw(t)
	if err != nil {
		err = comcodes.Look(err, lookValueParseBool, t)
	}
	return
}

// valueParseBoolRaw は ValueParseBool の本体（エラーの文に「見る引数」を付ける前）。
func valueParseBoolRaw(t string) (r *bool, err error) {
	defer bz.Catch(&err)
	return ParseBool(t), nil
}

// ValueParseNumber は数のゆれ（1,234・△5・(5)・¥1,234円・全角）を数にする。mode 0 そのまま・1 整数だけ・2 小数点以下の末尾の 0 を落とす。
func ValueParseNumber(t string, mode int) (r string, err error) {
	r, err = valueParseNumberRaw(t, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueParseNumber, t, mode)
	}
	return
}

// valueParseNumberRaw は ValueParseNumber の本体（エラーの文に「見る引数」を付ける前）。
func valueParseNumberRaw(t string, mode int) (r string, err error) {
	defer bz.Catch(&err)
	if mode < 0 || mode > 2 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	d := ReadNumber(t, mode)
	return FmtDec(d.V, d.S), nil
}

// ValueSetScale は小数点以下の桁数をそろえる（端数処理を選ぶ）。
func ValueSetScale(t string, scale, mode int) (r string, err error) {
	r, err = valueSetScaleRaw(t, scale, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueSetScale, t, scale, mode)
	}
	return
}

// valueSetScaleRaw は ValueSetScale の本体（エラーの文に「見る引数」を付ける前）。
func valueSetScaleRaw(t string, scale, mode int) (r string, err error) {
	defer bz.Catch(&err)
	return setScale(t, scale, mode), nil
}

func setScale(t string, scale, mode int) string {
	if scale < 0 || scale > 18 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	needMode4(mode)
	d := ReadNumber(t, 0)
	r := Rescale(d.V, d.S, scale, mode)
	if NDigits(r) > MaxDigits {
		panic(bz.RangeErr("範囲の外です", CodeNumberTooLong))
	}
	return FmtDec(r, scale)
}

// ValueFitDecimal は DECIMAL(全体の桁数, 小数点以下)に収める（整数部が溢れたら誤り）。
func ValueFitDecimal(t string, prec, scale, mode int) (r string, err error) {
	r, err = valueFitDecimalRaw(t, prec, scale, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueFitDecimal, t, prec, scale, mode)
	}
	return
}

// valueFitDecimalRaw は ValueFitDecimal の本体（エラーの文に「見る引数」を付ける前）。
func valueFitDecimalRaw(t string, prec, scale, mode int) (r string, err error) {
	defer bz.Catch(&err)
	return fitDecimal(t, prec, scale, mode), nil
}

func fitDecimal(t string, prec, scale, mode int) string {
	if prec < 1 || prec > MaxDigits || scale < 0 || scale > prec {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	needMode4(mode)
	d := ReadNumber(t, 0)
	r := Rescale(d.V, d.S, scale, mode)
	ip := new(big.Int).Quo(new(big.Int).Abs(r), bigPow10(scale))
	n := 0
	if ip.Sign() != 0 {
		n = len(ip.String())
	}
	if n > prec-scale {
		panic(bz.RangeErr("範囲の外です", CodeDecimalOverflow))
	}
	return FmtDec(r, scale)
}

// ValueFitInt は整数の型（8・16・32・64 ビット）に収まるか確かめる。
func ValueFitInt(t string, bits int, signed bool) (r string, err error) {
	r, err = valueFitIntRaw(t, bits, signed)
	if err != nil {
		err = comcodes.Look(err, lookValueFitInt, t, bits, signed)
	}
	return
}

// valueFitIntRaw は ValueFitInt の本体（エラーの文に「見る引数」を付ける前）。
func valueFitIntRaw(t string, bits int, signed bool) (r string, err error) {
	defer bz.Catch(&err)
	return fitInt(t, bits, signed), nil
}

func fitInt(t string, bits int, signed bool) string {
	if bits != 8 && bits != 16 && bits != 32 && bits != 64 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	d := ReadNumber(t, 1)
	var lo, hi *big.Int
	if signed {
		hi = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), uint(bits-1)), big.NewInt(1))
		lo = new(big.Int).Neg(new(big.Int).Lsh(big.NewInt(1), uint(bits-1)))
	} else {
		lo = big.NewInt(0)
		hi = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), uint(bits)), big.NewInt(1))
	}
	if d.V.Cmp(lo) < 0 || d.V.Cmp(hi) > 0 {
		panic(bz.RangeErr("範囲の外です", CodeIntOverflow))
	}
	return d.V.String()
}

// ValueLength は文字列の長さを数える（unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数）。
func ValueLength(t string, unit int) (r int, err error) {
	r, err = valueLengthRaw(t, unit)
	if err != nil {
		err = comcodes.Look(err, lookValueLength, t, unit)
	}
	return
}

// valueLengthRaw は ValueLength の本体（エラーの文に「見る引数」を付ける前）。
func valueLengthRaw(t string, unit int) (r int, err error) {
	defer bz.Catch(&err)
	if unit < 0 || unit > 2 {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	return TextLength(t, unit), nil
}

// ValueFitText は文字列を上限の長さに切る／誤りにする。mode 0 切る・1 誤り。
func ValueFitText(t string, mx, unit, mode int) (r string, err error) {
	r, err = valueFitTextRaw(t, mx, unit, mode)
	if err != nil {
		err = comcodes.Look(err, lookValueFitText, t, mx, unit, mode)
	}
	return
}

// valueFitTextRaw は ValueFitText の本体（エラーの文に「見る引数」を付ける前）。
func valueFitTextRaw(t string, mx, unit, mode int) (r string, err error) {
	defer bz.Catch(&err)
	return fitText(t, mx, unit, mode), nil
}

func fitText(t string, mx, unit, mode int) string {
	if mx < 1 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	if mx > MaxLen {
		panic(bz.RangeErr("範囲の外です", CodeValueTooLarge))
	}
	if unit < 0 || unit > 2 || (mode != 0 && mode != 1) {
		panic(bz.Invalid("不正な値です", comcodes.CodeBadEnum))
	}
	rs := []rune(t)
	lens := make([]int, len(rs)) // CP932 で表せない文字があれば、長さの判定より先に !INVALID
	for i, c := range rs {
		lens[i] = CharLen(c, unit)
	}
	total, k := 0, 0
	for k < len(rs) && total+lens[k] <= mx {
		total += lens[k]
		k++
	}
	if k < len(rs) && mode == 1 {
		panic(bz.RangeErr("範囲の外です", CodeTextTooLong))
	}
	return string(rs[:k])
}

// ValuePad は決まった幅まで詰める（ゼロ埋めなど）。side 0 左に詰める・1 右に詰める。
func ValuePad(t string, w int, fill string, side int) (r string, err error) {
	r, err = valuePadRaw(t, w, fill, side)
	if err != nil {
		err = comcodes.Look(err, lookValuePad, t, w, fill, side)
	}
	return
}

// valuePadRaw は ValuePad の本体（エラーの文に「見る引数」を付ける前）。
func valuePadRaw(t string, w int, fill string, side int) (r string, err error) {
	defer bz.Catch(&err)
	return pad(t, w, fill, side), nil
}

func pad(t string, w int, fill string, side int) string {
	if w < 0 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	if w > MaxLen {
		panic(bz.RangeErr("範囲の外です", CodeValueTooLarge))
	}
	if RuneLen(fill) != 1 || (side != 0 && side != 1) {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	n := RuneLen(t)
	if n >= w {
		return t
	}
	if side == 0 {
		return strings.Repeat(fill, w-n) + t
	}
	return t + strings.Repeat(fill, w-n)
}

// ValueSubstr は文字列を切り出す（1 始まり・文字単位）。
func ValueSubstr(t string, start, ln int) (r string, err error) {
	r, err = valueSubstrRaw(t, start, ln)
	if err != nil {
		err = comcodes.Look(err, lookValueSubstr, t, start, ln)
	}
	return
}

// valueSubstrRaw は ValueSubstr の本体（エラーの文に「見る引数」を付ける前）。
func valueSubstrRaw(t string, start, ln int) (r string, err error) {
	defer bz.Catch(&err)
	return substr(t, start, ln), nil
}

func substr(t string, start, ln int) string {
	if start < 1 || ln < 0 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	if start > MaxLen || ln > MaxLen {
		panic(bz.RangeErr("範囲の外です", CodeValueTooLarge))
	}
	rs := []rune(t)
	a := start - 1
	if a > len(rs) {
		a = len(rs)
	}
	b := a + ln
	if b > len(rs) {
		b = len(rs)
	}
	return string(rs[a:b])
}

// ValueSplitPart は区切り文字で分けて n 番目を取る（1 始まり。無ければ空）。
func ValueSplitPart(t, delim string, idx int) (r string, err error) {
	r, err = valueSplitPartRaw(t, delim, idx)
	if err != nil {
		err = comcodes.Look(err, lookValueSplitPart, t, delim, idx)
	}
	return
}

// valueSplitPartRaw は ValueSplitPart の本体（エラーの文に「見る引数」を付ける前）。
func valueSplitPartRaw(t, delim string, idx int) (r string, err error) {
	defer bz.Catch(&err)
	return splitPart(t, delim, idx), nil
}

func splitPart(t, delim string, idx int) string {
	if delim == "" || idx < 1 {
		panic(bz.Invalid("不正な値です", CodeBadArgument))
	}
	if idx > MaxLen {
		panic(bz.RangeErr("範囲の外です", CodeValueTooLarge))
	}
	parts := strings.Split(t, delim)
	if idx <= len(parts) {
		return parts[idx-1]
	}
	return ""
}
