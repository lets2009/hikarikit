package hkencoding

import (
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const maxMap = 10000 // 置き換え表の項目数の上限

// ================================================================ 外字の置き換え表（U+XXXX=U+YYYY,U+ZZZZ;…）

func parseU(tok string) (rune, bool) {
	if !strings.HasPrefix(tok, "U+") {
		return 0, false
	}
	h := tok[2:]
	if len(h) < 4 || len(h) > 6 {
		return 0, false
	}
	for i := 0; i < len(h); i++ {
		if strings.IndexByte(hexDigits, h[i]) < 0 {
			return 0, false
		}
	}
	v, _ := strconv.ParseInt(h, 16, 32)
	if v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF) {
		return 0, false
	}
	return rune(v), true
}

// parseMap は置き換え表 → {元の 1 文字: 置き換えの文字列}。誤りは !INVALID@map:何番目（1 始まり）。
func parseMap(m string) map[rune][]rune {
	out := map[rune][]rune{}
	if m == "" {
		return out
	}
	items := strings.Split(m, ";")
	if len(items) > maxMap {
		panic(bz.RangeErr("置き換え表の項目が多すぎます", CodeTableTooLarge))
	}
	for n, item := range items {
		where := "map:" + strconv.Itoa(n+1)
		i := strings.Index(item, "=")
		if i < 0 {
			panic(bz.InvalidW(where, "", CodeBadReplaceTable))
		}
		left, right := item[:i], item[i+1:]
		src, ok := parseU(left)
		if !ok {
			panic(bz.InvalidW(where, "", CodeBadReplaceTable))
		}
		dst := []rune{}
		if right != "" {
			for _, tok := range strings.Split(right, ",") {
				v, ok := parseU(tok)
				if !ok {
					panic(bz.InvalidW(where, "", CodeBadReplaceTable))
				}
				dst = append(dst, v)
			}
		}
		if _, dup := out[src]; len(dst) > 8 || dup {
			panic(bz.InvalidW(where, "", CodeBadReplaceTable))
		}
		out[src] = dst
	}
	return out
}

// ConvertApplyReplaceTable は置き換え表（U+301C=U+FF5E を ; でつなぐ。右が空なら削除）を 1 回だけ適用する。誤りは !INVALID@map:何番目。
func ConvertApplyReplaceTable(s, replaceMap string) (r string, err error) {
	r, err = convertApplyReplaceTableRaw(s, replaceMap)
	if err != nil {
		err = comcodes.Look(err, lookConvertApplyReplaceTable, s, replaceMap)
	}
	return
}

// convertApplyReplaceTableRaw は ConvertApplyReplaceTable の本体（エラーの文に「見る引数」を付ける前）。
func convertApplyReplaceTableRaw(s, replaceMap string) (r string, err error) {
	defer bz.Catch(&err)
	mp := parseMap(replaceMap)
	var out []rune
	for _, c := range s {
		if rep, ok := mp[c]; ok {
			out = append(out, rep...)
		} else {
			out = append(out, c)
		}
	}
	return string(out), nil
}

// ================================================================ UTF-8

// utf8Decode は厳密な UTF-8（最短形のみ・サロゲート・U+10FFFF 超は不可）。誤りは !INVALID@不正な並びの先頭のバイト位置。
func utf8Decode(d []byte) string {
	var out []rune
	n := len(d)
	for i := 0; i < n; {
		b := int(d[i])
		if b < 0x80 {
			out = append(out, rune(b))
			i++
			continue
		}
		var need, lo, hi int
		switch {
		case b >= 0xC2 && b <= 0xDF:
			need, lo, hi = 1, 0x80, 0xBF
		case b == 0xE0:
			need, lo, hi = 2, 0xA0, 0xBF
		case (b >= 0xE1 && b <= 0xEC) || b == 0xEE || b == 0xEF:
			need, lo, hi = 2, 0x80, 0xBF
		case b == 0xED:
			need, lo, hi = 2, 0x80, 0x9F
		case b == 0xF0:
			need, lo, hi = 3, 0x90, 0xBF
		case b >= 0xF1 && b <= 0xF3:
			need, lo, hi = 3, 0x80, 0xBF
		case b == 0xF4:
			need, lo, hi = 3, 0x80, 0x8F
		default:
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf8))
		}
		if i+need >= n {
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf8))
		}
		if !(lo <= int(d[i+1]) && int(d[i+1]) <= hi) {
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf8))
		}
		for k := 2; k <= need; k++ {
			if !(0x80 <= d[i+k] && d[i+k] <= 0xBF) {
				panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf8))
			}
		}
		var o int
		switch need {
		case 1:
			o = (b&0x1F)<<6 | int(d[i+1]&0x3F)
		case 2:
			o = (b&0x0F)<<12 | int(d[i+1]&0x3F)<<6 | int(d[i+2]&0x3F)
		default:
			o = (b&0x07)<<18 | int(d[i+1]&0x3F)<<12 | int(d[i+2]&0x3F)<<6 | int(d[i+3]&0x3F)
		}
		out = append(out, rune(o))
		i += need + 1
	}
	return string(out)
}

// Utf8Encode は文字列 → UTF-8 のバイト列（BOM は付けない）。
func Utf8Encode(s string) (r []byte, err error) {
	defer bz.Catch(&err)
	var out []byte
	for _, c := range s {
		o := int(c)
		switch {
		case o < 0x80:
			out = append(out, byte(o))
		case o < 0x800:
			out = append(out, byte(0xC0|o>>6), byte(0x80|o&0x3F))
		case o < 0x10000:
			out = append(out, byte(0xE0|o>>12), byte(0x80|(o>>6)&0x3F), byte(0x80|o&0x3F))
		default:
			out = append(out, byte(0xF0|o>>18), byte(0x80|(o>>12)&0x3F), byte(0x80|(o>>6)&0x3F), byte(0x80|o&0x3F))
		}
	}
	if out == nil {
		out = []byte{}
	}
	return out, nil
}

// Utf8Decode は UTF-8 のバイト列 → 文字列。最短形でない・サロゲート・U+10FFFF 超は !INVALID@不正な並びの先頭のバイト位置。BOM は残す。
func Utf8Decode(data []byte) (r string, err error) {
	r, err = utf8DecodeRaw(data)
	if err != nil {
		err = comcodes.Look(err, lookUtf8Decode, data)
	}
	return
}

// utf8DecodeRaw は Utf8Decode の本体（エラーの文に「見る引数」を付ける前）。
func utf8DecodeRaw(data []byte) (r string, err error) {
	defer bz.Catch(&err)
	return utf8Decode(data), nil
}

// Utf8IsValid は UTF-8 として正しいか。
func Utf8IsValid(data []byte) (r bool, err error) {
	defer bz.Catch(&err)
	ok := bz.Try(func() { utf8Decode(data) }) == nil
	return ok, nil
}

// ================================================================ UTF-16

// Utf16Encode は文字列 → UTF-16 のバイト列。endian 0 ビッグ・1 リトル。bom が true なら先頭に BOM（U+FEFF）を付ける。
func Utf16Encode(s string, endian int, bom bool) (r []byte, err error) {
	r, err = utf16EncodeRaw(s, endian, bom)
	if err != nil {
		err = comcodes.Look(err, lookUtf16Encode, s, endian, bom)
	}
	return
}

// utf16EncodeRaw は Utf16Encode の本体（エラーの文に「見る引数」を付ける前）。
func utf16EncodeRaw(s string, endian int, bom bool) (r []byte, err error) {
	defer bz.Catch(&err)
	if endian != 0 && endian != 1 {
		panic(bz.Invalid("バイト順が不正です", comcodes.CodeBadEnum))
	}
	var units []int
	if bom {
		units = append(units, 0xFEFF)
	}
	for _, c := range s {
		o := int(c)
		if o >= 0x10000 {
			o -= 0x10000
			units = append(units, 0xD800|o>>10, 0xDC00|o&0x3FF)
		} else {
			units = append(units, o)
		}
	}
	out := []byte{}
	for _, u := range units {
		if endian == 0 {
			out = append(out, byte(u>>8), byte(u&0xFF))
		} else {
			out = append(out, byte(u&0xFF), byte(u>>8))
		}
	}
	return out, nil
}

// Utf16Decode は UTF-16 のバイト列 → 文字列。対のないサロゲート・奇数の長さは !INVALID@バイト位置。
// endian 2 は先頭の BOM で判定して取り除く（無ければ !INVALID@0）。
func Utf16Decode(d []byte, endian int) (r string, err error) {
	r, err = utf16DecodeRaw(d, endian)
	if err != nil {
		err = comcodes.Look(err, lookUtf16Decode, d, endian)
	}
	return
}

// utf16DecodeRaw は Utf16Decode の本体（エラーの文に「見る引数」を付ける前）。
func utf16DecodeRaw(d []byte, endian int) (r string, err error) {
	defer bz.Catch(&err)
	if endian < 0 || endian > 2 {
		panic(bz.Invalid("バイト順が不正です", comcodes.CodeBadEnum))
	}
	start := 0
	if endian == 2 {
		switch {
		case len(d) >= 2 && d[0] == 0xFE && d[1] == 0xFF:
			endian = 0
		case len(d) >= 2 && d[0] == 0xFF && d[1] == 0xFE:
			endian = 1
		default:
			panic(bz.InvalidW("0", "", CodeNoBom))
		}
		start = 2
	}
	unit := func(i int) int {
		if endian == 0 {
			return int(d[i])<<8 | int(d[i+1])
		}
		return int(d[i+1])<<8 | int(d[i])
	}
	var out []rune
	n := len(d)
	for i := start; i < n; {
		if i+1 >= n {
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf16))
		}
		u := unit(i)
		switch {
		case u >= 0xD800 && u <= 0xDBFF:
			if i+3 >= n {
				panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf16))
			}
			v := unit(i + 2)
			if !(v >= 0xDC00 && v <= 0xDFFF) {
				panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf16))
			}
			out = append(out, rune(0x10000+((u-0xD800)<<10)+(v-0xDC00)))
			i += 4
		case u >= 0xDC00 && u <= 0xDFFF:
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadUtf16))
		default:
			out = append(out, rune(u))
			i += 2
		}
	}
	return string(out), nil
}

// ================================================================ BOM

func hasPrefix(d []byte, p ...byte) bool {
	if len(d) < len(p) {
		return false
	}
	for i, b := range p {
		if d[i] != b {
			return false
		}
	}
	return true
}

func bomKind(d []byte) (string, int) {
	switch {
	case hasPrefix(d, 0xEF, 0xBB, 0xBF):
		return "utf8", 3
	case hasPrefix(d, 0xFF, 0xFE, 0x00, 0x00):
		return "utf32le", 4
	case hasPrefix(d, 0x00, 0x00, 0xFE, 0xFF):
		return "utf32be", 4
	case hasPrefix(d, 0xFF, 0xFE):
		return "utf16le", 2
	case hasPrefix(d, 0xFE, 0xFF):
		return "utf16be", 2
	}
	return "none", 0
}

// BomDetect は BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none。
func BomDetect(data []byte) (r string, err error) {
	defer bz.Catch(&err)
	k, _ := bomKind(data)
	return k, nil
}

// BomStrip は先頭の BOM を取り除く（無ければそのまま）。
func BomStrip(data []byte) (r []byte, err error) {
	defer bz.Catch(&err)
	_, n := bomKind(data)
	return append([]byte{}, data[n:]...), nil
}

// ================================================================ CP932

type piece struct {
	pos int
	c   rune
}

// cp932Pieces は (元の位置, 置き換えたあとの文字) の並び。
func cp932Pieces(s string, mp map[rune][]rune) []piece {
	var out []piece
	for i, c := range []rune(s) {
		if r, ok := mp[c]; ok {
			for _, rc := range r {
				out = append(out, piece{i, rc})
			}
		} else {
			out = append(out, piece{i, c})
		}
	}
	return out
}

// Cp932Encode は文字列 → CP932 のバイト列。置き換え表を先に適用する。onError（変換できない文字）0 エラー（!INVALID@位置）・1 ?・2 〓・3 読み飛ばす。
func Cp932Encode(s string, onError int, replaceMap string) (r []byte, err error) {
	r, err = cp932EncodeRaw(s, onError, replaceMap)
	if err != nil {
		err = comcodes.Look(err, lookCp932Encode, s, onError, replaceMap)
	}
	return
}

// cp932EncodeRaw は Cp932Encode の本体（エラーの文に「見る引数」を付ける前）。
func cp932EncodeRaw(s string, onError int, replaceMap string) (r []byte, err error) {
	defer bz.Catch(&err)
	if onError < 0 || onError > 3 {
		panic(bz.Invalid("変換できない文字の扱いが不正です", comcodes.CodeBadEnum))
	}
	mp := parseMap(replaceMap)
	out := []byte{}
	for _, p := range cp932Pieces(s, mp) {
		b, ok := Cp932EncodeChar(p.c)
		if !ok {
			switch onError {
			case 0:
				panic(bz.InvalidW(strconv.Itoa(p.pos), "", CodeCharNotConvertible))
			case 1:
				b = []byte("?")
			case 2:
				b, _ = Cp932EncodeChar('〓')
			default:
				continue
			}
		}
		out = append(out, b...)
	}
	return out, nil
}

// Cp932FindUnconvertible は CP932 に変換できない最初の文字の位置（置き換え表を適用したあと）。無ければ -1。
func Cp932FindUnconvertible(s, replaceMap string) (r int64, err error) {
	r, err = cp932FindUnconvertibleRaw(s, replaceMap)
	if err != nil {
		err = comcodes.Look(err, lookCp932FindUnconvertible, s, replaceMap)
	}
	return
}

// cp932FindUnconvertibleRaw は Cp932FindUnconvertible の本体（エラーの文に「見る引数」を付ける前）。
func cp932FindUnconvertibleRaw(s, replaceMap string) (r int64, err error) {
	defer bz.Catch(&err)
	mp := parseMap(replaceMap)
	for _, p := range cp932Pieces(s, mp) {
		if _, ok := Cp932EncodeChar(p.c); !ok {
			return int64(p.pos), nil
		}
	}
	return -1, nil
}

// Cp932Decode は CP932 のバイト列 → 文字列。onError（読めないバイト）0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。
func Cp932Decode(d []byte, onError int) (r string, err error) {
	r, err = cp932DecodeRaw(d, onError)
	if err != nil {
		err = comcodes.Look(err, lookCp932Decode, d, onError)
	}
	return
}

// cp932DecodeRaw は Cp932Decode の本体（エラーの文に「見る引数」を付ける前）。
func cp932DecodeRaw(d []byte, onError int) (r string, err error) {
	defer bz.Catch(&err)
	if onError < 0 || onError > 2 {
		panic(bz.Invalid("読めないバイトの扱いが不正です", comcodes.CodeBadEnum))
	}
	var out []rune
	for i := 0; i < len(d); {
		c, ok, n := Cp932DecodeAt(d, i)
		if !ok {
			if onError == 0 {
				panic(bz.InvalidW(strconv.Itoa(i), "", CodeBadBytes))
			}
			if onError == 1 {
				out = append(out, fffd)
			}
		} else {
			out = append(out, c)
		}
		i += n
	}
	return string(out), nil
}

// ================================================================ EBCDIC（日本語）

// EbcdicEncode は文字列 → EBCDIC のバイト列。ccsid は 37・290・930・939・1390・1399。onError 0 エラー（!INVALID@位置）・1 代わりの文字（3F）・2 読み飛ばす。
func EbcdicEncode(s string, ccsid, onError int) (r []byte, err error) {
	r, err = ebcdicEncodeRaw(s, ccsid, onError)
	if err != nil {
		err = comcodes.Look(err, lookEbcdicEncode, s, ccsid, onError)
	}
	return
}

// ebcdicEncodeRaw は EbcdicEncode の本体（エラーの文に「見る引数」を付ける前）。
func ebcdicEncodeRaw(s string, ccsid, onError int) (r []byte, err error) {
	defer bz.Catch(&err)
	c := ebcdicCodec(ccsid)
	if onError < 0 || onError > 2 {
		panic(bz.Invalid("変換できない文字の扱いが不正です", comcodes.CodeBadEnum))
	}
	out := c.encode([]rune(s), onError)
	if out == nil {
		out = []byte{}
	}
	return out, nil
}

// EbcdicDecode は EBCDIC のバイト列 → 文字列。onError 0 エラー（!INVALID@バイト位置）・1 U+FFFD・2 読み飛ばす。
func EbcdicDecode(data []byte, ccsid, onError int) (r string, err error) {
	r, err = ebcdicDecodeRaw(data, ccsid, onError)
	if err != nil {
		err = comcodes.Look(err, lookEbcdicDecode, data, ccsid, onError)
	}
	return
}

// ebcdicDecodeRaw は EbcdicDecode の本体（エラーの文に「見る引数」を付ける前）。
func ebcdicDecodeRaw(data []byte, ccsid, onError int) (r string, err error) {
	defer bz.Catch(&err)
	c := ebcdicCodec(ccsid)
	if onError < 0 || onError > 2 {
		panic(bz.Invalid("読めないバイトの扱いが不正です", comcodes.CodeBadEnum))
	}
	return c.decode(data, onError), nil
}

// EbcdicFindUnconvertible は変換できない最初の文字の位置。無ければ -1。
func EbcdicFindUnconvertible(s string, ccsid int) (r int64, err error) {
	r, err = ebcdicFindUnconvertibleRaw(s, ccsid)
	if err != nil {
		err = comcodes.Look(err, lookEbcdicFindUnconvertible, s, ccsid)
	}
	return
}

// ebcdicFindUnconvertibleRaw は EbcdicFindUnconvertible の本体（エラーの文に「見る引数」を付ける前）。
func ebcdicFindUnconvertibleRaw(s string, ccsid int) (r int64, err error) {
	defer bz.Catch(&err)
	c := ebcdicCodec(ccsid)
	rs := []rune(s)
	for i := 0; i < len(rs); {
		length, _, _, ok := c.find(rs, i)
		if !ok {
			return int64(i), nil
		}
		i += length
	}
	return -1, nil
}

// EbcdicIsValid は EBCDIC として読めるか（シフトの閉じ忘れも誤り）。
func EbcdicIsValid(data []byte, ccsid int) (r bool, err error) {
	r, err = ebcdicIsValidRaw(data, ccsid)
	if err != nil {
		err = comcodes.Look(err, lookEbcdicIsValid, data, ccsid)
	}
	return
}

// ebcdicIsValidRaw は EbcdicIsValid の本体（エラーの文に「見る引数」を付ける前）。
func ebcdicIsValidRaw(data []byte, ccsid int) (r bool, err error) {
	defer bz.Catch(&err)
	c := ebcdicCodec(ccsid)
	ok := bz.Try(func() { c.decode(data, 0) }) == nil
	return ok, nil
}

// ================================================================ 利用者の表

// CustomCheckTable は表を読んで検査し、変換の項目数（so・si を除く）を返す。
func CustomCheckTable(table string) (r int64, err error) {
	r, err = customCheckTableRaw(table)
	if err != nil {
		err = comcodes.Look(err, lookCustomCheckTable, table)
	}
	return
}

// customCheckTableRaw は CustomCheckTable の本体（エラーの文に「見る引数」を付ける前）。
func customCheckTableRaw(table string) (r int64, err error) {
	defer bz.Catch(&err)
	parseCustom(table)
	var n int64
	if table != "" {
		for _, it := range strings.Split(table, ";") {
			if !strings.HasPrefix(it, "so=") && !strings.HasPrefix(it, "si=") {
				n++
			}
		}
	}
	return n, nil
}

// CustomEncode は文字列 → バイト列。onError 0 エラー・1 代わりの文字（3F）・2 読み飛ばす。
func CustomEncode(s, table string, onError int) (r []byte, err error) {
	r, err = customEncodeRaw(s, table, onError)
	if err != nil {
		err = comcodes.Look(err, lookCustomEncode, s, table, onError)
	}
	return
}

// customEncodeRaw は CustomEncode の本体（エラーの文に「見る引数」を付ける前）。
func customEncodeRaw(s, table string, onError int) (r []byte, err error) {
	defer bz.Catch(&err)
	c := parseCustom(table)
	if onError < 0 || onError > 2 {
		panic(bz.Invalid("変換できない文字の扱いが不正です", comcodes.CodeBadEnum))
	}
	out := c.encode([]rune(s), onError)
	if out == nil {
		out = []byte{}
	}
	return out, nil
}

// CustomDecode はバイト列 → 文字列。onError 0 エラー・1 U+FFFD・2 読み飛ばす。
func CustomDecode(data []byte, table string, onError int) (r string, err error) {
	r, err = customDecodeRaw(data, table, onError)
	if err != nil {
		err = comcodes.Look(err, lookCustomDecode, data, table, onError)
	}
	return
}

// customDecodeRaw は CustomDecode の本体（エラーの文に「見る引数」を付ける前）。
func customDecodeRaw(data []byte, table string, onError int) (r string, err error) {
	defer bz.Catch(&err)
	c := parseCustom(table)
	if onError < 0 || onError > 2 {
		panic(bz.Invalid("読めないバイトの扱いが不正です", comcodes.CodeBadEnum))
	}
	return c.decode(data, onError), nil
}
