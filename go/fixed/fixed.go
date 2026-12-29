package fixed

import (
	"sort"
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	enc "mileage-techno.com/hikarikit/encoding"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	maxWidth  = 100000 // 幅・レコードの長さの上限（バイト）
	maxFields = 1000
)

func charWidth(c rune, other, pos int) int {
	w, ok := enc.Cp932CharWidth(c)
	if !ok {
		if other == 0 {
			panic(bz.InvalidW(strconv.Itoa(pos), "", CodeCharNotInCp932))
		}
		return other
	}
	return w
}

func otherOK(other int) {
	if other < 0 || other > 2 {
		panic(bz.Invalid("CP932 に無い文字の扱いが不正です", comcodes.CodeBadEnum))
	}
}

func widthArg(width int64) {
	if width < 0 {
		panic(bz.Invalid("幅が負です", CodeBadWidth))
	}
	if width > maxWidth {
		panic(bz.RangeErr("幅が大きすぎます", CodeWidthTooLarge))
	}
}

func byteLength(s []rune, other int) int {
	n := 0
	for i, c := range s {
		n += charWidth(c, other, i)
	}
	return n
}

func truncate(s []rune, width int, other int) []rune {
	tot := 0
	for i, c := range s {
		w := charWidth(c, other, i)
		if tot+w > width {
			return s[:i]
		}
		tot += w
	}
	return s
}

// WidthByteLength は CP932 に直したときのバイト数。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える。
func WidthByteLength(s string, other int) (r int64, err error) {
	r, err = widthByteLengthRaw(s, other)
	if err != nil {
		err = comcodes.Look(err, lookWidthByteLength, s, other)
	}
	return
}

// widthByteLengthRaw は WidthByteLength の本体（エラーの文に「見る引数」を付ける前）。
func widthByteLengthRaw(s string, other int) (r int64, err error) {
	defer bz.Catch(&err)
	otherOK(other)
	return int64(byteLength([]rune(s), other)), nil
}

// WidthFits は width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE。
func WidthFits(s string, width int64, other int) (r bool, err error) {
	r, err = widthFitsRaw(s, width, other)
	if err != nil {
		err = comcodes.Look(err, lookWidthFits, s, width, other)
	}
	return
}

// widthFitsRaw は WidthFits の本体（エラーの文に「見る引数」を付ける前）。
func widthFitsRaw(s string, width int64, other int) (r bool, err error) {
	defer bz.Catch(&err)
	otherOK(other)
	widthArg(width)
	return int64(byteLength([]rune(s), other)) <= width, nil
}

// WidthTruncate は width バイトに収まる先頭の部分（全角を半分に切らない）。
func WidthTruncate(s string, width int64, other int) (r string, err error) {
	r, err = widthTruncateRaw(s, width, other)
	if err != nil {
		err = comcodes.Look(err, lookWidthTruncate, s, width, other)
	}
	return
}

// widthTruncateRaw は WidthTruncate の本体（エラーの文に「見る引数」を付ける前）。
func widthTruncateRaw(s string, width int64, other int) (r string, err error) {
	defer bz.Catch(&err)
	otherOK(other)
	widthArg(width)
	return string(truncate([]rune(s), int(width), other)), nil
}

func fillWidth(fill string) int {
	rs := []rune(fill)
	if len(rs) != 1 {
		panic(bz.Invalid("埋め文字は 1 文字です", CodeBadFillLength))
	}
	w, ok := enc.Cp932CharWidth(rs[0])
	if !ok {
		panic(bz.Invalid("埋め文字が CP932 に無い文字です", CodeFillNotInCp932))
	}
	return w
}

func pad(s string, width int64, fill string, overflow, other int, left bool) string {
	otherOK(other)
	widthArg(width)
	if overflow != 0 && overflow != 1 {
		panic(bz.Invalid("あふれたときの扱いが不正です", comcodes.CodeBadEnum))
	}
	fw := fillWidth(fill)
	rs := []rune(s)
	n := byteLength(rs, other)
	if int64(n) > width {
		if overflow == 0 {
			panic(bz.RangeErr("幅を超えています", CodeValueTooLong))
		}
		rs = truncate(rs, int(width), other)
		n = byteLength(rs, other)
	}
	rem := int(width) - n
	p := strings.Repeat(fill, rem/fw)
	if rem%fw != 0 {
		p += " " // 全角の埋め文字で 1 バイト余るときは半角空白 1 つ
	}
	if left {
		return p + string(rs)
	}
	return string(rs) + p
}

// PadLjust は左に寄せて右を fill で埋める（幅は CP932 のバイト）。overflow は幅を超えたときの扱い: 0 !RANGE・1 切り詰める。
func PadLjust(s string, width int64, fill string, overflow, other int) (r string, err error) {
	r, err = padLjustRaw(s, width, fill, overflow, other)
	if err != nil {
		err = comcodes.Look(err, lookPadLjust, s, width, fill, overflow, other)
	}
	return
}

// padLjustRaw は PadLjust の本体（エラーの文に「見る引数」を付ける前）。
func padLjustRaw(s string, width int64, fill string, overflow, other int) (r string, err error) {
	defer bz.Catch(&err)
	return pad(s, width, fill, overflow, other, false), nil
}

// PadRjust は右に寄せて左を fill で埋める。
func PadRjust(s string, width int64, fill string, overflow, other int) (r string, err error) {
	r, err = padRjustRaw(s, width, fill, overflow, other)
	if err != nil {
		err = comcodes.Look(err, lookPadRjust, s, width, fill, overflow, other)
	}
	return
}

// padRjustRaw は PadRjust の本体（エラーの文に「見る引数」を付ける前）。
func padRjustRaw(s string, width int64, fill string, overflow, other int) (r string, err error) {
	defer bz.Catch(&err)
	return pad(s, width, fill, overflow, other, true), nil
}

func absStr(n int64) string {
	if n < 0 {
		return strconv.FormatUint(uint64(-(n+1))+1, 10)
	}
	return strconv.FormatInt(n, 10)
}

// PadZeroPad は数を width 桁に 0 埋め。sign 0 負の数は !INVALID・1 先頭に - を付ける（- も 1 桁に数える）。width が 1 未満は !INVALID。
func PadZeroPad(n, width int64, sign int) (r string, err error) {
	r, err = padZeroPadRaw(n, width, sign)
	if err != nil {
		err = comcodes.Look(err, lookPadZeroPad, n, width, sign)
	}
	return
}

// padZeroPadRaw は PadZeroPad の本体（エラーの文に「見る引数」を付ける前）。
func padZeroPadRaw(n, width int64, sign int) (r string, err error) {
	defer bz.Catch(&err)
	widthArg(width)
	if sign != 0 && sign != 1 {
		panic(bz.Invalid("符号の扱いが不正です", comcodes.CodeBadEnum))
	}
	if width < 1 {
		panic(bz.Invalid("幅は 1 以上です", CodeBadWidth))
	}
	w := int(width)
	if n < 0 {
		if sign == 0 {
			panic(bz.Invalid("負の数です", CodeNegativeNotAllowed))
		}
		d := absStr(n)
		if len(d)+1 > w {
			panic(bz.RangeErr("桁があふれます", CodeDigitsOverflow))
		}
		return "-" + strings.Repeat("0", w-1-len(d)) + d, nil
	}
	d := absStr(n)
	if len(d) > w {
		panic(bz.RangeErr("桁があふれます", CodeDigitsOverflow))
	}
	return strings.Repeat("0", w-len(d)) + d, nil
}

// ---------------------------------------------------------------- 項目の定義

type field struct {
	name    string
	pos, ln int
	kind    byte
}

func isAl(c rune) bool { return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') }

func isName(n string) bool {
	rs := []rune(n)
	if len(rs) == 0 || !(isAl(rs[0]) || rs[0] == '_') {
		return false
	}
	for _, c := range rs {
		if !(isAl(c) || (c >= '0' && c <= '9') || c == '_') {
			return false
		}
	}
	return true
}

// parseSpec は [(名前, 位置(1 始まり), 長さ, 種類)]。誤りは !INVALID@何番目（1 始まり）、大きすぎるのは !RANGE。
func parseSpec(spec string) []field {
	if spec == "" {
		panic(bz.InvalidW("1", "", CodeSpecEmpty))
	}
	items := strings.Split(spec, ",")
	if len(items) > maxFields {
		panic(bz.RangeErr("項目が多すぎます", CodeTooManyFields))
	}
	var out []field
	names := map[string]bool{}
	for i, it := range items {
		n := strconv.Itoa(i + 1)
		p := strings.Split(it, ":")
		if len(p) != 4 || !isName(p[0]) || len(p[3]) != 1 || !strings.Contains("XMC9S", p[3]) {
			panic(bz.InvalidW(n, "", CodeBadFieldDefinition))
		}
		for _, x := range p[1:3] {
			if !bizcore.IsASCIIDigits(x) || len(x) > 9 {
				panic(bz.InvalidW(n, "", CodeBadFieldDefinition))
			}
		}
		pos, _ := strconv.Atoi(p[1])
		ln, _ := strconv.Atoi(p[2])
		if pos < 1 || ln < 1 {
			panic(bz.InvalidW(n, "", CodeBadFieldDefinition))
		}
		if pos+ln-1 > maxWidth {
			panic(bz.RangeErr("レコードが長すぎます", CodeRecordTooLong))
		}
		if p[3] == "M" && ln%2 != 0 {
			panic(bz.InvalidW(n, "", CodeBadFieldDefinition))
		}
		if p[0][0] != '_' {
			if names[p[0]] {
				panic(bz.InvalidW(n, "", CodeBadFieldDefinition))
			}
			names[p[0]] = true
		}
		out = append(out, field{p[0], pos, ln, p[3][0]})
	}
	type span struct{ a, b, i int }
	spans := make([]span, len(out))
	for i, f := range out {
		spans[i] = span{f.pos, f.pos + f.ln - 1, i + 1}
	}
	sort.Slice(spans, func(x, y int) bool {
		if spans[x].a != spans[y].a {
			return spans[x].a < spans[y].a
		}
		if spans[x].b != spans[y].b {
			return spans[x].b < spans[y].b
		}
		return spans[x].i < spans[y].i
	})
	for k := 0; k+1 < len(spans); k++ {
		a, b := spans[k], spans[k+1]
		if b.a <= a.b {
			m := a.i
			if b.i > m {
				m = b.i
			}
			panic(bz.InvalidW(strconv.Itoa(m), "", CodeBadFieldDefinition))
		}
	}
	return out
}

func recLen(fs []field) int {
	m := 0
	for _, f := range fs {
		if e := f.pos + f.ln - 1; e > m {
			m = e
		}
	}
	return m
}

type dchar struct {
	c rune
	n int
}

func isDigitsStr(s string) bool {
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

// decodeField はバイト列 → 値。形が合わなければ !PARSE。
func decodeField(raw []byte, kind byte) string {
	var chars []dchar
	for i := 0; i < len(raw); {
		c, ok, n := enc.Cp932DecodeAt(raw, i)
		if !ok {
			panic(bz.ParseErr("CP932 として読めません", CodeBadCp932Bytes))
		}
		chars = append(chars, dchar{c, n})
		i += n
	}
	str := func() string {
		rs := make([]rune, len(chars))
		for i, c := range chars {
			rs[i] = c.c
		}
		return string(rs)
	}
	switch kind {
	case 'X':
		for _, c := range chars {
			if c.n != 1 {
				panic(bz.ParseErr("半角の項目に全角があります", CodeFieldKindMismatch))
			}
		}
		return strings.TrimRight(str(), " ")
	case 'M':
		for _, c := range chars {
			if c.n != 2 {
				panic(bz.ParseErr("全角の項目に半角があります", CodeFieldKindMismatch))
			}
		}
		return strings.TrimRight(str(), "　")
	case 'C':
		return strings.TrimRight(str(), " ")
	}
	for _, b := range raw {
		if b >= 0x80 {
			panic(bz.ParseErr("数字の項目に半角英数以外があります", CodeNotANumber))
		}
	}
	t := string(raw)
	if strings.Trim(t, " ") == "" {
		return ""
	}
	// 9 は右詰め・左ゼロ埋め、S は先頭に符号（負だけ）。前後の空白は許さない（空白だけの項目は空）
	neg := false
	if kind == 'S' && (t[0] == '-' || t[0] == '+') {
		neg = t[0] == '-'
		t = t[1:]
	}
	if t == "" || !isDigitsStr(t) {
		panic(bz.ParseErr("数字の項目が数字ではありません", CodeNotANumber))
	}
	t = strings.TrimLeft(t, "0")
	if t == "" {
		t = "0"
	}
	if neg && t != "0" {
		return "-" + t
	}
	return t
}

func splitBytes(data []byte, spec string) [][]string {
	fs := parseSpec(spec)
	if len(data) != recLen(fs) {
		panic(bz.ParseErr("レコードの長さが定義と違います", CodeRecordLengthMismatch))
	}
	out := [][]string{}
	for _, f := range fs {
		if f.name[0] == '_' {
			continue
		}
		out = append(out, []string{f.name, decodeField(data[f.pos-1:f.pos-1+f.ln], f.kind)})
	}
	return out
}

func lineBytes(line string) []byte {
	var out []byte
	for i, c := range []rune(line) {
		b, ok := enc.Cp932EncodeChar(c)
		if !ok {
			panic(bz.InvalidW(strconv.Itoa(i), "", CodeCharNotInCp932))
		}
		out = append(out, b...)
	}
	return out
}

// encodeField は値 → ちょうど ln バイト。
func encodeField(name, value string, ln int, kind byte) []byte {
	var b []byte
	if e := tryInvalid(func() { b = lineBytes(value) }); e {
		panic(bz.InvalidAt(name, "", CodeCharNotInCp932))
	}
	vr := []rune(value)
	var pad []byte
	switch kind {
	case 'X':
		for _, x := range b {
			if x >= 0x80 && !(x >= 0xA1 && x <= 0xDF) {
				panic(bz.InvalidAt(name, "", CodeValueKindMismatch))
			}
		}
		pad = []byte{' '} // 1 バイトの文字だけが残るので、バイト数と文字数は同じ
	case 'M':
		if len(b) != 2*len(vr) {
			panic(bz.InvalidAt(name, "", CodeValueKindMismatch))
		}
		pad, _ = enc.Cp932EncodeChar('　')
	case 'C':
		pad = []byte{' '}
	default:
		if value == "" {
			return []byte(strings.Repeat(" ", ln))
		}
		t := value
		neg := false
		if kind == 'S' && t[0] == '-' {
			neg, t = true, t[1:]
		}
		if t == "" || !isDigitsStr(t) {
			panic(bz.InvalidAt(name, "", CodeValueNotANumber))
		}
		t = strings.TrimLeft(t, "0")
		if t == "" {
			t = "0"
		}
		if t == "0" {
			neg = false
		}
		digits := t
		if neg {
			digits = "-" + t
		}
		if len(digits) > ln {
			panic(bz.RangeErr("桁があふれます", CodeDigitsOverflow))
		}
		if neg {
			return []byte("-" + strings.Repeat("0", ln-len(digits)) + t)
		}
		return []byte(strings.Repeat("0", ln-len(digits)) + t)
	}
	if len(b) > ln {
		panic(bz.RangeErr("項目の長さを超えています", CodeValueTooLong))
	}
	out := append([]byte{}, b...)
	for k := 0; k < (ln-len(b))/len(pad); k++ {
		out = append(out, pad...)
	}
	return out
}

// tryInvalid は f が bizcore のエラーで panic したら true。
func tryInvalid(f func()) (failed bool) { return bz.Try(f) != nil }

func joinBytes(spec string, table [][]string) []byte {
	bz.NeedColumns(table, 2) // 行の列の数が決まった形（名前|値）と違う（!PROTOCOL）。引数の形なので spec の検査より先
	fs := parseSpec(spec)
	vals := map[string]string{}
	var order []string
	for _, row := range table {
		if _, dup := vals[row[0]]; dup {
			panic(bz.InvalidAt(row[0], "", CodeFieldNameMismatch))
		}
		vals[row[0]] = row[1]
		order = append(order, row[0])
	}
	names := map[string]bool{}
	for _, f := range fs {
		if f.name[0] != '_' {
			names[f.name] = true
		}
	}
	for _, k := range order {
		if !names[k] {
			panic(bz.InvalidAt(k, "", CodeFieldNameMismatch))
		}
	}
	buf := []byte(strings.Repeat(" ", recLen(fs)))
	for _, f := range fs {
		if f.name[0] == '_' {
			continue
		}
		v, ok := vals[f.name]
		if !ok {
			panic(bz.InvalidAt(f.name, "", CodeFieldNameMismatch))
		}
		copy(buf[f.pos-1:f.pos-1+f.ln], encodeField(f.name, v, f.ln, f.kind))
	}
	return buf
}

// RecordRecordLength はレコードの長さ（バイト）。
func RecordRecordLength(spec string) (r int64, err error) {
	r, err = recordRecordLengthRaw(spec)
	if err != nil {
		err = comcodes.Look(err, lookRecordRecordLength, spec)
	}
	return
}

// recordRecordLengthRaw は RecordRecordLength の本体（エラーの文に「見る引数」を付ける前）。
func recordRecordLengthRaw(spec string) (r int64, err error) {
	defer bz.Catch(&err)
	return int64(recLen(parseSpec(spec))), nil
}

// RecordSplit は 1 行（文字列）を項目に切る → [[名前, 値], …]（名前が _ で始まる項目は含めない）。
// CP932 に無い文字は !INVALID@位置・長さの違いは !PARSE。
func RecordSplit(line, spec string) (r [][]string, err error) {
	r, err = recordSplitRaw(line, spec)
	if err != nil {
		err = comcodes.Look(err, lookRecordSplit, line, spec)
	}
	return
}

// recordSplitRaw は RecordSplit の本体（エラーの文に「見る引数」を付ける前）。
func recordSplitRaw(line, spec string) (r [][]string, err error) {
	defer bz.Catch(&err)
	parseSpec(spec)
	return splitBytes(lineBytes(line), spec), nil
}

// RecordSplitHex は 1 レコード（CP932 のバイト列）を項目に切る。
func RecordSplitHex(data []byte, spec string) (r [][]string, err error) {
	r, err = recordSplitHexRaw(data, spec)
	if err != nil {
		err = comcodes.Look(err, lookRecordSplitHex, data, spec)
	}
	return
}

// recordSplitHexRaw は RecordSplitHex の本体（エラーの文に「見る引数」を付ける前）。
func recordSplitHexRaw(data []byte, spec string) (r [][]string, err error) {
	defer bz.Catch(&err)
	return splitBytes(data, spec), nil
}

// RecordJoinHex は項目の表（[[名前, 値], …]）からレコードのバイト列を作る。足りない項目・知らない名前・重複は !INVALID@名前。
func RecordJoinHex(spec string, table [][]string) (r []byte, err error) {
	r, err = recordJoinHexRaw(spec, table)
	if err != nil {
		err = comcodes.Look(err, lookRecordJoinHex, spec, table)
	}
	return
}

// recordJoinHexRaw は RecordJoinHex の本体（エラーの文に「見る引数」を付ける前）。
func recordJoinHexRaw(spec string, table [][]string) (r []byte, err error) {
	defer bz.Catch(&err)
	return joinBytes(spec, table), nil
}

// RecordJoin は項目の表からレコードの文字列を作る（CP932 で読み戻した文字列）。
func RecordJoin(spec string, table [][]string) (r string, err error) {
	r, err = recordJoinRaw(spec, table)
	if err != nil {
		err = comcodes.Look(err, lookRecordJoin, spec, table)
	}
	return
}

// recordJoinRaw は RecordJoin の本体（エラーの文に「見る引数」を付ける前）。
func recordJoinRaw(spec string, table [][]string) (r string, err error) {
	defer bz.Catch(&err)
	b := joinBytes(spec, table)
	var out []rune
	for i := 0; i < len(b); {
		c, _, n := enc.Cp932DecodeAt(b, i) // joinBytes が作ったバイト列は CP932 として正しい
		out = append(out, c)
		i += n
	}
	return string(out), nil
}
