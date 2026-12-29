package decimalformat

import (
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	maxDigits      = 18 // 桁数（PICTURE の 9 の数）の上限。値は 64 ビットの整数に入る
	maxPackedBytes = 16 // パック 10 進の読み取りで受けるバイト数（31 桁＋符号）
	maxZonedBytes  = 31
)

func checkDigits(digits int) {
	if digits < 1 || digits > maxDigits {
		panic(bz.Invalid("桁数が 1〜18 の外です", CodeBadDigitCount))
	}
}

func checkEnum(v, n int) {
	if v < 0 || v >= n {
		panic(bz.Invalid("番号が不正です", comcodes.CodeBadEnum))
	}
}

func pow10(k int) int64 {
	v := int64(1)
	for i := 0; i < k; i++ {
		v *= 10
	}
	return v
}

// storeMagnitude は書き込む値 → (絶対値, 負か)。overflow 0 は入らなければ !RANGE、1 は PICTURE の桁数で上位を切り捨てる（TRUNC(STD)）。
func storeMagnitude(value int64, digits int, signed bool, overflow int) (int64, bool) {
	if overflow != 0 && overflow != 1 {
		panic(bz.Invalid("あふれの扱いの番号が不正です", comcodes.CodeBadEnum))
	}
	lim := pow10(digits)
	neg := value < 0
	a := value
	if neg {
		a = -a
	}
	if overflow == 0 {
		if a >= lim || (neg && !signed) {
			panic(bz.RangeErr("桁があふれます", CodeDigitsOverflow))
		}
		return a, neg
	}
	a %= lim
	if !signed {
		neg = false
	}
	if a == 0 {
		neg = false
	}
	return a, neg
}

func padDigits(a int64, digits int) string {
	s := strconv.FormatInt(a, 10)
	if len(s) < digits {
		s = strings.Repeat("0", digits-len(s)) + s
	}
	return s
}

// digitsToInt は 10 進の数字の文字列（先頭の 0 を含んでよい・空は 0）を 18 桁以内なら整数にする。18 桁を超えるなら !RANGE。
func digitsToInt(d string) int64 {
	t := strings.TrimLeft(d, "0")
	if len(t) > 18 {
		panic(bz.RangeErr("18 桁を超えます", CodeValueTooManyDigits))
	}
	if t == "" {
		return 0
	}
	v, _ := strconv.ParseInt(t, 10, 64)
	return v
}

func hexOf(b []byte) string {
	const h = "0123456789abcdef"
	out := make([]byte, 0, len(b)*2)
	for _, c := range b {
		out = append(out, h[c>>4], h[c&15])
	}
	return string(out)
}

// ---------------------------------------------------------------- パック 10 進（COMP-3）

// packedSign は符号の半バイト → (負か, 有効か)。
func packedSign(sign int, style int, signed bool) (bool, bool) {
	if style == 2 { // GnuCOBOL: D なら負、それ以外はすべて正
		return sign == 0xD, true
	}
	if !signed { // 符号なし: F だけ
		return false, sign == 0xF
	}
	if style == 0 { // IBM NOPFD: C・D・F
		switch sign {
		case 0xC, 0xF:
			return false, true
		case 0xD:
			return true, true
		}
		return false, false
	}
	switch sign { // IBM ALT: A〜F
	case 0xA, 0xC, 0xE, 0xF:
		return false, true
	case 0xB, 0xD:
		return true, true
	}
	return false, false
}

// packedRead は (絶対値の桁の文字列, 負か, 読めない理由のエラー番号)。形が読めなければ番号が入る（!PARSE）。読めれば番号は空。
func packedRead(data []byte, style int, signed bool) (string, bool, string) {
	if len(data) == 0 {
		return "", false, CodeEmptyData
	}
	h := hexOf(data)
	nib := make([]int, len(h))
	for i := 0; i < len(h); i++ {
		v, _ := strconv.ParseInt(h[i:i+1], 16, 32)
		nib[i] = int(v)
	}
	var b strings.Builder
	for _, d := range nib[:len(nib)-1] {
		if d > 9 {
			return "", false, CodeBadDigitByte
		}
		b.WriteByte(byte('0' + d))
	}
	neg, ok := packedSign(nib[len(nib)-1], style, signed)
	if !ok {
		return "", false, CodeBadSign
	}
	return b.String(), neg, ""
}

// PackedEncode は値をパック 10 進にする。positiveSign: 0 は C・1 は F（符号つきの正）。overflow: 0 は入らなければ !RANGE・1 は桁数で上位を切り捨てる。
// 符号なしは符号の半バイトが F。
func PackedEncode(value int64, digits int, signed bool, positiveSign, overflow int) (r []byte, err error) {
	r, err = packedEncodeRaw(value, digits, signed, positiveSign, overflow)
	if err != nil {
		err = comcodes.Look(err, lookPackedEncode, value, digits, signed, positiveSign, overflow)
	}
	return
}

// packedEncodeRaw は PackedEncode の本体（エラーの文に「見る引数」を付ける前）。
func packedEncodeRaw(value int64, digits int, signed bool, positiveSign, overflow int) (r []byte, err error) {
	defer bz.Catch(&err)
	checkEnum(positiveSign, 2)
	checkEnum(overflow, 2)
	bz.CheckLongArg(value)
	checkDigits(digits)
	a, neg := storeMagnitude(value, digits, signed, overflow)
	var sign int
	switch {
	case !signed:
		sign = 0xF
	case neg:
		sign = 0xD
	case positiveSign == 0:
		sign = 0xC
	default:
		sign = 0xF
	}
	nibbles := padDigits(a, digits)
	if digits%2 == 0 {
		nibbles = "0" + nibbles
	}
	nibbles += string("0123456789abcdef"[sign])
	out := make([]byte, len(nibbles)/2)
	for i := range out {
		v, _ := strconv.ParseUint(nibbles[2*i:2*i+2], 16, 8)
		out[i] = byte(v)
	}
	return out, nil
}

// PackedDecode はパック 10 進を読む。style: 0 IBM（C・D・F）・1 IBM 拡張（A〜F）・2 GnuCOBOL（D だけ負）。
// 読めなければ !PARSE。16 バイトを超える・18 桁を超える値は !RANGE。
func PackedDecode(data []byte, style int, signed bool) (r int64, err error) {
	r, err = packedDecodeRaw(data, style, signed)
	if err != nil {
		err = comcodes.Look(err, lookPackedDecode, data, style, signed)
	}
	return
}

// packedDecodeRaw は PackedDecode の本体（エラーの文に「見る引数」を付ける前）。
func packedDecodeRaw(data []byte, style int, signed bool) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 3)
	digits, neg, why := packedRead(data, style, signed)
	if why != "" {
		panic(bz.ParseErr("読み取れません", why))
	}
	if len(data) > maxPackedBytes {
		panic(bz.RangeErr("バイト数が多すぎます", CodeTooManyBytes))
	}
	v := digitsToInt(digits)
	if neg {
		v = -v
	}
	return v, nil
}

// PackedIsValid はパック 10 進として正しいか（数値クラステスト）。形が読めなければ偽。style の番号の誤りは !INVALID。
func PackedIsValid(data []byte, style int, signed bool) (r bool, err error) {
	r, err = packedIsValidRaw(data, style, signed)
	if err != nil {
		err = comcodes.Look(err, lookPackedIsValid, data, style, signed)
	}
	return
}

// packedIsValidRaw は PackedIsValid の本体（エラーの文に「見る引数」を付ける前）。
func packedIsValidRaw(data []byte, style int, signed bool) (r bool, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 3)
	_, _, why := packedRead(data, style, signed)
	return why == "", nil
}

// ---------------------------------------------------------------- ゾーン 10 進

const (
	posLetters = "{ABCDEFGHI"
	negLetters = "}JKLMNOPQR"
)

// zonedRead は packedRead と同じ形で、ゾーン 10 進を読む。
func zonedRead(data []byte, style int, signed bool) (string, bool, string) {
	if len(data) == 0 {
		return "", false, CodeEmptyData
	}
	var digs strings.Builder
	neg := false
	for i, b := range data {
		last := i == len(data)-1
		var d int
		switch style {
		case 0, 1:
			z, dd := int(b>>4), int(b&15)
			if dd > 9 {
				return "", false, CodeBadDigitByte
			}
			d = dd
			if !last || !signed {
				if z != 0xF {
					return "", false, CodeBadDigitByte
				}
			} else {
				var n, ok bool
				if style == 0 {
					switch z {
					case 0xC, 0xF:
						n, ok = false, true
					case 0xD:
						n, ok = true, true
					}
				} else {
					switch z {
					case 0xA, 0xC, 0xE, 0xF:
						n, ok = false, true
					case 0xB, 0xD:
						n, ok = true, true
					}
				}
				if !ok {
					return "", false, CodeBadSign
				}
				neg = n
			}
		case 2:
			switch {
			case b >= 0x30 && b <= 0x39:
				d = int(b) - 0x30
			case last && signed && b >= 0x70 && b <= 0x79:
				d, neg = int(b)-0x70, true
			default:
				return "", false, CodeBadDigitByte
			}
		default:
			if last && signed {
				if b < 128 && strings.IndexByte(posLetters, b) >= 0 {
					d = strings.IndexByte(posLetters, b)
				} else if b < 128 && strings.IndexByte(negLetters, b) >= 0 {
					d, neg = strings.IndexByte(negLetters, b), true
				} else {
					return "", false, CodeBadSign
				}
			} else if b >= 0x30 && b <= 0x39 {
				d = int(b) - 0x30
			} else {
				return "", false, CodeBadDigitByte
			}
		}
		digs.WriteByte(byte('0' + d))
	}
	return digs.String(), neg, ""
}

// ZonedEncode は値をゾーン 10 進にする。style: 0 EBCDIC（F0〜F9・符号は最後のゾーン C/D/F）・1 EBCDIC 拡張・2 ASCII（負は 0x70〜0x79）・
// 3 ASCII の文字の符号（正 { A〜I・負 } J〜R）。positiveSign は EBCDIC だけ（0 C・1 F）。
func ZonedEncode(value int64, digits int, signed bool, style, positiveSign, overflow int) (r []byte, err error) {
	r, err = zonedEncodeRaw(value, digits, signed, style, positiveSign, overflow)
	if err != nil {
		err = comcodes.Look(err, lookZonedEncode, value, digits, signed, style, positiveSign, overflow)
	}
	return
}

// zonedEncodeRaw は ZonedEncode の本体（エラーの文に「見る引数」を付ける前）。
func zonedEncodeRaw(value int64, digits int, signed bool, style, positiveSign, overflow int) (r []byte, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 4)
	checkEnum(positiveSign, 2)
	checkEnum(overflow, 2)
	bz.CheckLongArg(value)
	checkDigits(digits)
	a, neg := storeMagnitude(value, digits, signed, overflow)
	ds := padDigits(a, digits)
	out := make([]byte, 0, digits)
	ebcdic := style == 0 || style == 1
	for i := 0; i < len(ds); i++ {
		d := int(ds[i] - '0')
		last := i == digits-1
		switch {
		case ebcdic:
			zone := 0xF
			if last && signed {
				switch {
				case neg:
					zone = 0xD
				case positiveSign == 0:
					zone = 0xC
				default:
					zone = 0xF
				}
			}
			out = append(out, byte(zone*16+d))
		case style == 2:
			base := 0x30
			if last && signed && neg {
				base = 0x70
			}
			out = append(out, byte(base+d))
		default:
			if last && signed {
				if neg {
					out = append(out, negLetters[d])
				} else {
					out = append(out, posLetters[d])
				}
			} else {
				out = append(out, byte(0x30+d))
			}
		}
	}
	return out, nil
}

// ZonedDecode はゾーン 10 進を読む。読めなければ !PARSE。31 バイトを超える・18 桁を超える値は !RANGE。
func ZonedDecode(data []byte, style int, signed bool) (r int64, err error) {
	r, err = zonedDecodeRaw(data, style, signed)
	if err != nil {
		err = comcodes.Look(err, lookZonedDecode, data, style, signed)
	}
	return
}

// zonedDecodeRaw は ZonedDecode の本体（エラーの文に「見る引数」を付ける前）。
func zonedDecodeRaw(data []byte, style int, signed bool) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 4)
	digits, neg, why := zonedRead(data, style, signed)
	if why != "" {
		panic(bz.ParseErr("読み取れません", why))
	}
	if len(data) > maxZonedBytes {
		panic(bz.RangeErr("バイト数が多すぎます", CodeTooManyBytes))
	}
	v := digitsToInt(digits)
	if neg {
		v = -v
	}
	return v, nil
}

// ZonedIsValid はゾーン 10 進として正しいか。形が読めなければ偽。style の番号の誤りは !INVALID。
func ZonedIsValid(data []byte, style int, signed bool) (r bool, err error) {
	r, err = zonedIsValidRaw(data, style, signed)
	if err != nil {
		err = comcodes.Look(err, lookZonedIsValid, data, style, signed)
	}
	return
}

// zonedIsValidRaw は ZonedIsValid の本体（エラーの文に「見る引数」を付ける前）。
func zonedIsValidRaw(data []byte, style int, signed bool) (r bool, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 4)
	_, _, why := zonedRead(data, style, signed)
	return why == "", nil
}

// ---------------------------------------------------------------- バイナリ（COMP）

func binSize(digits, table int) int {
	if table == 0 { // 2-4-8（GnuCOBOL の ibm-strict と同じ）
		switch {
		case digits <= 4:
			return 2
		case digits <= 9:
			return 4
		}
		return 8
	}
	switch { // 1-2-4-8（GnuCOBOL の既定）
	case digits <= 2:
		return 1
	case digits <= 4:
		return 2
	case digits <= 9:
		return 4
	}
	return 8
}

// BinarySize は桁数 → バイト数。
func BinarySize(digits, table int) (r int, err error) {
	r, err = binarySizeRaw(digits, table)
	if err != nil {
		err = comcodes.Look(err, lookBinarySize, digits, table)
	}
	return
}

// binarySizeRaw は BinarySize の本体（エラーの文に「見る引数」を付ける前）。
func binarySizeRaw(digits, table int) (r int, err error) {
	defer bz.Catch(&err)
	checkEnum(table, 2)
	checkDigits(digits)
	return binSize(digits, table), nil
}

// BinaryEncode は値をバイナリにする。endian: 0 ビッグ・1 リトル。overflow: 0 入らなければ !RANGE・1 桁数で上位を切り捨てる・
// 2 TRUNC(BIN)（バイト数の境界で切る・2 の補数）。
func BinaryEncode(value int64, digits int, signed bool, endian, table, overflow int) (r []byte, err error) {
	r, err = binaryEncodeRaw(value, digits, signed, endian, table, overflow)
	if err != nil {
		err = comcodes.Look(err, lookBinaryEncode, value, digits, signed, endian, table, overflow)
	}
	return
}

// binaryEncodeRaw は BinaryEncode の本体（エラーの文に「見る引数」を付ける前）。
func binaryEncodeRaw(value int64, digits int, signed bool, endian, table, overflow int) (r []byte, err error) {
	defer bz.Catch(&err)
	checkEnum(endian, 2)
	checkEnum(table, 2)
	checkEnum(overflow, 3)
	bz.CheckLongArg(value)
	checkDigits(digits)
	size := binSize(digits, table)
	var v uint64
	if overflow == 2 {
		v = uint64(value)
	} else {
		a, neg := storeMagnitude(value, digits, signed, overflow)
		if neg {
			a = -a
		}
		v = uint64(a)
	}
	out := make([]byte, size)
	for i := 0; i < size; i++ {
		b := byte(v >> (8 * uint(i)))
		if endian == 0 {
			out[size-1-i] = b
		} else {
			out[i] = b
		}
	}
	return out, nil
}

// BinaryDecode はバイナリを読む。長さが合わなければ !PARSE。check なら PICTURE の桁数に収まらない値は !RANGE。
func BinaryDecode(data []byte, digits int, signed bool, endian, table int, check bool) (r int64, err error) {
	r, err = binaryDecodeRaw(data, digits, signed, endian, table, check)
	if err != nil {
		err = comcodes.Look(err, lookBinaryDecode, data, digits, signed, endian, table, check)
	}
	return
}

// binaryDecodeRaw は BinaryDecode の本体（エラーの文に「見る引数」を付ける前）。
func binaryDecodeRaw(data []byte, digits int, signed bool, endian, table int, check bool) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(endian, 2)
	checkEnum(table, 2)
	checkDigits(digits)
	size := binSize(digits, table)
	if len(data) != size {
		panic(bz.ParseErr("バイト数が合いません", CodeByteLengthMismatch))
	}
	var u uint64
	for i := 0; i < size; i++ {
		var b byte
		if endian == 0 {
			b = data[i]
		} else {
			b = data[size-1-i]
		}
		u = u<<8 | uint64(b)
	}
	var v int64
	if size == 8 {
		if signed {
			v = int64(u)
			if v == -9223372036854775808 {
				panic(bz.RangeErr("64 ビットに入りません", bizcore.CodeInt64Overflow))
			}
		} else {
			if u > 9223372036854775807 {
				panic(bz.RangeErr("64 ビットに入りません", bizcore.CodeInt64Overflow))
			}
			v = int64(u)
		}
	} else {
		v = int64(u)
		if signed && u >= uint64(1)<<(uint(size)*8-1) {
			v -= int64(1) << (uint(size) * 8)
		}
	}
	a := v
	if a < 0 {
		a = -a
	}
	if check && a >= pow10(digits) {
		panic(bz.RangeErr("PICTURE の桁数に収まりません", CodePictureOverflow))
	}
	return v, nil
}
