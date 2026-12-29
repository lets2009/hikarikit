package numtext

import (
	"math/big"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	amountLimit = int64(1000000000000000)    // 金額（円）の絶対値はこの値未満
	fixedLimit  = int64(1000000000000000000) // 固定小数（整数）の絶対値はこの値未満

	textMax      = 100 // 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE）
	runIntMax    = 18  // 数字の並び 1 つの整数部の桁数の上限
	runFracAmt   = 6   // parse_amount の数字の並び 1 つの小数部の桁数の上限
	runFracFixed = 18  // parse_fixed の小数部の桁数の上限
	spaces       = " 　"
	negMarks     = "-▲△"
	signChars    = "-+▲△"
	kanjiMax     = 60
	kanjiLimit   = int64(10000000000000000) // 10^16
)

var unitFactor = []int64{1, 1000, 10000, 1000000, 10000000, 100000000}

func pow10(k int) int64 {
	v := int64(1)
	for i := 0; i < k; i++ {
		v *= 10
	}
	return v
}

func checkEnum(v, n int) {
	if v < 0 || v >= n {
		panic(bz.Invalid("番号が不正です", comcodes.CodeBadEnum))
	}
}

func toHalf(s string) string {
	s = bz.FullwidthASCIIToHalf(s)
	s = strings.ReplaceAll(s, "−", "-")
	return strings.ReplaceAll(s, "￥", "¥")
}

func trimSp(s string) string  { return strings.Trim(s, spaces) }
func ltrimSp(s string) string { return strings.TrimLeft(s, spaces) }
func rtrimSp(s string) string { return strings.TrimRight(s, spaces) }

// firstRune は文字列の先頭の 1 文字（空なら 0）。
func firstRune(s string) rune {
	for _, c := range s {
		return c
	}
	return 0
}

// dropFirst は先頭の 1 文字を除く。
func dropFirst(s string) string {
	for i := range s {
		if i > 0 {
			return s[i:]
		}
	}
	return ""
}

// stripWrappers は符号・かっこ・通貨記号・円 を取り除いて (本体, 負か) を返す。読めなければ !PARSE。
func stripWrappers(text string) (string, bool) {
	if len([]rune(text)) > textMax {
		panic(bz.ParseErr("文字列が長すぎます", CodeTextTooLong))
	}
	t := trimSp(toHalf(text))
	var signs []rune
	if strings.HasPrefix(t, "(") && strings.HasSuffix(t, ")") && len(t) >= 2 {
		signs = append(signs, '(')
		t = trimSp(t[1 : len(t)-1])
	}
	if t != "" && strings.ContainsRune(signChars, firstRune(t)) {
		signs = append(signs, firstRune(t))
		t = ltrimSp(dropFirst(t))
	}
	cur := false
	if strings.HasPrefix(t, "¥") {
		cur = true
		t = ltrimSp(strings.TrimPrefix(t, "¥"))
	}
	if t != "" && strings.ContainsRune(signChars, firstRune(t)) {
		signs = append(signs, firstRune(t))
		t = ltrimSp(dropFirst(t))
	}
	if strings.HasSuffix(t, "円") {
		if cur {
			panic(bz.ParseErr("¥ と 円 が両方あります", CodeCurrencyMarkConflict))
		}
		t = rtrimSp(strings.TrimSuffix(t, "円"))
	}
	if len(signs) > 1 {
		panic(bz.ParseErr("符号が 2 つあります", CodeTooManySigns))
	}
	neg := len(signs) > 0 && (signs[0] == '(' || strings.ContainsRune(negMarks, signs[0]))
	return t, neg
}

func isDig(c rune) bool { return c >= '0' && c <= '9' }

// matchNum は s の pos から数字の並び（桁区切り・小数点あり）を読む。(終わり, 整数部, 小数部, 読めたか)。
// 正規表現 (?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)? と同じ（最長の桁区切りの組を先に取る）。
func matchNum(s []rune, pos int) (int, string, string, bool) {
	r := 0
	for pos+r < len(s) && isDig(s[pos+r]) {
		r++
	}
	if r == 0 {
		return pos, "", "", false
	}
	end := pos + r
	var ip []rune
	ip = append(ip, s[pos:end]...)
	if r <= 3 {
		k, groups := end, 0
		var acc []rune
		acc = append(acc, s[pos:end]...)
		for k+4 <= len(s) && s[k] == ',' && isDig(s[k+1]) && isDig(s[k+2]) && isDig(s[k+3]) {
			acc = append(acc, s[k+1], s[k+2], s[k+3])
			k += 4
			groups++
		}
		if groups >= 1 {
			end, ip = k, acc
		}
	}
	fp := ""
	if end+1 < len(s) && s[end] == '.' && isDig(s[end+1]) {
		k := end + 1
		for k < len(s) && isDig(s[k]) {
			k++
		}
		fp = string(s[end+1 : k])
		end = k
	}
	return end, string(ip), fp, true
}

// numValue は数字の並び → (整数部と小数部をつなげた整数, 小数部の桁数)。桁数の上限超過は flags に記録（あとで !RANGE）。
func numValue(ip, fp string, fracMax int, flags *bool) (*big.Int, int) {
	if len(ip) > runIntMax || len(fp) > fracMax {
		*flags = true
		return new(big.Int), 0
	}
	v, _ := new(big.Int).SetString(ip+fp, 10)
	return v, len(fp)
}

func bigPow10(k int) *big.Int { return new(big.Int).Exp(big.NewInt(10), big.NewInt(int64(k)), nil) }

var (
	smallUnit = map[rune]int{'千': 3, '百': 2, '十': 1}
	bigUnit   = map[rune]int{'兆': 3, '億': 2, '万': 1}
	kScale    = bigPow10(runFracAmt)
)

// ParseFixed は数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
// 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE。
func ParseFixed(text string, scale, rounding int) (r int64, err error) {
	r, err = parseFixedRaw(text, scale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookParseFixed, text, scale, rounding)
	}
	return
}

// parseFixedRaw は ParseFixed の本体（エラーの文に「見る引数」を付ける前）。
func parseFixedRaw(text string, scale, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(rounding)
	if scale < 0 || scale > 9 {
		panic(bz.Invalid("小数点以下の桁数が 0〜9 の外です", bizcore.CodeBadDigits))
	}
	body, neg := stripWrappers(text)
	br := []rune(body)
	end, ip, fp, ok := matchNum(br, 0)
	if !ok || end != len(br) {
		panic(bz.ParseErr("数字として読めません", CodeNotANumber))
	}
	flags := false
	u, f := numValue(ip, fp, runFracFixed, &flags)
	if flags {
		panic(bz.RangeErr("桁数が多すぎます", CodeTooManyDigits))
	}
	v := bz.BigRoundDiv(new(big.Int).Mul(u, bigPow10(scale)), bigPow10(f), rounding)
	if v.Cmp(big.NewInt(fixedLimit)) >= 0 {
		panic(bz.RangeErr("範囲の外です", CodeValueOutOfRange))
	}
	if neg {
		v.Neg(v)
	}
	return v.Int64(), nil
}

// ParseAmount は数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
// 読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで。
func ParseAmount(text string, rounding int) (r int64, err error) {
	r, err = parseAmountRaw(text, rounding)
	if err != nil {
		err = comcodes.Look(err, lookParseAmount, text, rounding)
	}
	return
}

// parseAmountRaw は ParseAmount の本体（エラーの文に「見る引数」を付ける前）。
func parseAmountRaw(text string, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(rounding)
	body, neg := stripWrappers(text)
	if body == "" {
		panic(bz.ParseErr("数字がありません", CodeNotANumber))
	}
	b := []rune(body)
	flags := false
	// num は数字の並び（無ければ nil）を 10^6 倍の整数にしたもの
	numAt := func(pos int) (*big.Int, int) {
		end, ip, fp, ok := matchNum(b, pos)
		if !ok {
			return nil, pos
		}
		u, f := numValue(ip, fp, runFracAmt, &flags)
		return new(big.Int).Mul(u, bigPow10(runFracAmt-f)), end
	}
	pos, n := 0, len(b)
	lastBig := 4
	total := new(big.Int)
	for {
		sec := new(big.Int)
		lastSmall, anyTerm := 4, false
		for {
			var num *big.Int
			num, pos = numAt(pos)
			if pos < n {
				if o, ok := smallUnit[b[pos]]; ok {
					if o >= lastSmall {
						panic(bz.ParseErr("単位の順序が不正です", CodeBadUnitOrder))
					}
					m := kScale
					if num != nil {
						m = num
					}
					sec.Add(sec, new(big.Int).Mul(m, bigPow10(o)))
					lastSmall = o
					pos++
					anyTerm = true
					continue
				}
			}
			if num != nil {
				sec.Add(sec, num)
				anyTerm = true
			}
			break
		}
		if !anyTerm {
			panic(bz.ParseErr("数字がありません", CodeNotANumber))
		}
		if pos < n {
			if o, ok := bigUnit[b[pos]]; ok {
				if o >= lastBig {
					panic(bz.ParseErr("単位の順序が不正です", CodeBadUnitOrder))
				}
				total.Add(total, new(big.Int).Mul(sec, bigPow10(4*o)))
				lastBig = o
				pos++
				if pos == n {
					break
				}
				continue
			}
		}
		total.Add(total, sec)
		if pos != n {
			panic(bz.ParseErr("読めない文字があります", CodeNotANumber))
		}
		break
	}
	if flags {
		panic(bz.RangeErr("桁数が多すぎます", CodeTooManyDigits))
	}
	v := bz.BigRoundDiv(total, kScale, rounding)
	if v.Cmp(big.NewInt(amountLimit)) >= 0 {
		panic(bz.RangeErr("範囲の外です", CodeValueOutOfRange))
	}
	if neg {
		v.Neg(v)
	}
	return v.Int64(), nil
}

// ---------------------------------------------------------------- 漢数字・大字の読み取り

var (
	kd = map[rune]int{'〇': 0, '一': 1, '二': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9, '壱': 1, '弐': 2, '参': 3}
	ks = map[rune]int{'十': 1, '拾': 1, '百': 2, '千': 3}
	kb = map[rune]int{'万': 1, '億': 2, '兆': 3}
)

// KanjiParse は漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。money の書き出しの逆。読めなければ !PARSE（60 文字まで）。
// 位取りの書き方（二〇二六）は 16 桁を超えると !RANGE。
func KanjiParse(text string) (r int64, err error) {
	r, err = kanjiParseRaw(text)
	if err != nil {
		err = comcodes.Look(err, lookKanjiParse, text)
	}
	return
}

// kanjiParseRaw は KanjiParse の本体（エラーの文に「見る引数」を付ける前）。
func kanjiParseRaw(text string) (r int64, err error) {
	defer bz.Catch(&err)
	if len([]rune(text)) > kanjiMax {
		panic(bz.ParseErr("文字列が長すぎます", CodeTextTooLong))
	}
	t := text
	t = strings.TrimPrefix(t, "金")
	if strings.HasSuffix(t, "円也") {
		t = strings.TrimSuffix(t, "円也")
	} else if strings.HasSuffix(t, "円") {
		t = strings.TrimSuffix(t, "円")
	}
	if t == "" {
		panic(bz.ParseErr("数字がありません", CodeNotANumber))
	}
	if t == "零" {
		return 0, nil
	}
	tr := []rune(t)
	allKD := true
	for _, c := range tr {
		if _, ok := kd[c]; !ok {
			allKD = false
			break
		}
	}
	if allKD { // 位取りの書き方（二〇二六）。一桁だけ（一）もここ
		if len(tr) > 16 {
			panic(bz.RangeErr("桁数が多すぎます", CodeTooManyDigits))
		}
		var v int64
		for _, c := range tr {
			v = v*10 + int64(kd[c])
		}
		return v, nil
	}
	pos, n := 0, len(tr)
	lastBig := 4
	var total int64
	for {
		var sec int64
		lastSmall, anyTerm := 4, false
		for {
			d := -1
			if pos < n {
				if v, ok := kd[tr[pos]]; ok && tr[pos] != '〇' {
					d = v
					pos++
				}
			}
			if pos < n {
				if o, ok := ks[tr[pos]]; ok {
					if o >= lastSmall {
						panic(bz.ParseErr("単位の順序が不正です", CodeBadUnitOrder))
					}
					m := int64(1)
					if d >= 0 {
						m = int64(d)
					}
					sec += m * pow10(o)
					lastSmall = o
					pos++
					anyTerm = true
					continue
				}
			}
			if d >= 0 {
				sec += int64(d)
				anyTerm = true
			}
			break
		}
		if !anyTerm {
			panic(bz.ParseErr("数字がありません", CodeNotANumber))
		}
		if pos < n {
			if o, ok := kb[tr[pos]]; ok {
				if o >= lastBig {
					panic(bz.ParseErr("単位の順序が不正です", CodeBadUnitOrder))
				}
				total += sec * pow10(4*o)
				lastBig = o
				pos++
				if pos == n {
					break
				}
				continue
			}
		}
		total += sec
		if pos != n {
			panic(bz.ParseErr("読めない文字があります", CodeNotANumber))
		}
		break
	}
	return total, nil
}

// KanjiToPositional は数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE。
func KanjiToPositional(number int64) (r string, err error) {
	r, err = kanjiToPositionalRaw(number)
	if err != nil {
		err = comcodes.Look(err, lookKanjiToPositional, number)
	}
	return
}

// kanjiToPositionalRaw は KanjiToPositional の本体（エラーの文に「見る引数」を付ける前）。
func kanjiToPositionalRaw(number int64) (r string, err error) {
	defer bz.Catch(&err)
	bz.CheckLongArg(number)
	if number < 0 || number >= kanjiLimit {
		panic(bz.RangeErr("範囲の外です", CodeValueOutOfRange))
	}
	digits := []rune("〇一二三四五六七八九")
	var out []rune
	for _, c := range itoa(number) {
		out = append(out, digits[c-'0'])
	}
	return string(out), nil
}

func itoa(n int64) string { return big.NewInt(n).String() }

// ---------------------------------------------------------------- 書き出し

// commas は 10 進の数字の文字列を 3 桁区切りにする。
func commas(digits string) string {
	n := len(digits)
	if n <= 3 {
		return digits
	}
	var b strings.Builder
	pre := n % 3
	if pre > 0 {
		b.WriteString(digits[:pre])
	}
	for i := pre; i < n; i += 3 {
		if b.Len() > 0 {
			b.WriteByte(',')
		}
		b.WriteString(digits[i : i+3])
	}
	return b.String()
}

func absStr(v int64) string {
	x := big.NewInt(v)
	return x.Abs(x).String()
}

// FormatFixed は固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。withComma なら整数部を 3 桁区切り。
func FormatFixed(value int64, scale int, withComma bool) (r string, err error) {
	r, err = formatFixedRaw(value, scale, withComma)
	if err != nil {
		err = comcodes.Look(err, lookFormatFixed, value, scale, withComma)
	}
	return
}

// formatFixedRaw は FormatFixed の本体（エラーの文に「見る引数」を付ける前）。
func formatFixedRaw(value int64, scale int, withComma bool) (r string, err error) {
	defer bz.Catch(&err)
	bz.CheckLongArg(value)
	if scale < 0 || scale > 18 {
		panic(bz.Invalid("小数点以下の桁数が 0〜18 の外です", CodeScaleOutOfRange))
	}
	s := absStr(value)
	if len(s) < scale+1 {
		s = strings.Repeat("0", scale+1-len(s)) + s
	}
	ip, fp := s, ""
	if scale > 0 {
		ip, fp = s[:len(s)-scale], s[len(s)-scale:]
	}
	if withComma {
		ip = commas(ip)
	}
	out := ip
	if scale > 0 {
		out += "." + fp
	}
	if value < 0 {
		out = "-" + out
	}
	return out, nil
}

// FormatNegative は負の金額の書き方（3 桁区切りつき）。style: 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)。0 以上は符号なし。
func FormatNegative(amount int64, style int) (r string, err error) {
	r, err = formatNegativeRaw(amount, style)
	if err != nil {
		err = comcodes.Look(err, lookFormatNegative, amount, style)
	}
	return
}

// formatNegativeRaw は FormatNegative の本体（エラーの文に「見る引数」を付ける前）。
func formatNegativeRaw(amount int64, style int) (r string, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 4)
	bz.CheckLongArg(amount)
	s := commas(absStr(amount))
	if amount >= 0 {
		return s, nil
	}
	return []string{"-" + s, "▲" + s, "△" + s, "(" + s + ")"}[style], nil
}

// FormatManOku は 3億5,000万 の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）。
func FormatManOku(amount int64, style int) (r string, err error) {
	r, err = formatManOkuRaw(amount, style)
	if err != nil {
		err = comcodes.Look(err, lookFormatManOku, amount, style)
	}
	return
}

// formatManOkuRaw は FormatManOku の本体（エラーの文に「見る引数」を付ける前）。
func formatManOkuRaw(amount int64, style int) (r string, err error) {
	defer bz.Catch(&err)
	checkEnum(style, 2)
	bz.CheckLongArg(amount)
	a := amount
	if a < 0 {
		a = -a
	}
	if a >= kanjiLimit {
		panic(bz.RangeErr("範囲の外です", CodeValueOutOfRange))
	}
	parts := []struct {
		v int64
		u string
	}{{a / pow10(12), "兆"}, {a / pow10(8) % 10000, "億"}, {a / 10000 % 10000, "万"}, {a % 10000, ""}}
	var b strings.Builder
	for _, p := range parts {
		if p.v != 0 {
			b.WriteString(commas(itoa(p.v)) + p.u)
		}
	}
	s := b.String()
	if s == "" {
		s = "0"
	}
	if style == 1 {
		s += "円"
	}
	if amount < 0 {
		s = "-" + s
	}
	return s, nil
}

func absI(v int64) int64 {
	if v < 0 {
		return -v
	}
	return v
}

// FormatToUnit は金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。
// unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円。|amount| ≥ 10^15・結果 ≥ 10^18 は !RANGE。
func FormatToUnit(amount int64, unit, scale, rounding int) (r int64, err error) {
	r, err = formatToUnitRaw(amount, unit, scale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookFormatToUnit, amount, unit, scale, rounding)
	}
	return
}

// formatToUnitRaw は FormatToUnit の本体（エラーの文に「見る引数」を付ける前）。
func formatToUnitRaw(amount int64, unit, scale, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(unit, 6)
	bz.CheckRoundMode(rounding)
	bz.CheckLongArg(amount)
	if scale < 0 || scale > 9 {
		panic(bz.Invalid("小数点以下の桁数が 0〜9 の外です", bizcore.CodeBadDigits))
	}
	if absI(amount) >= amountLimit {
		panic(bz.RangeErr("金額が範囲の外です", CodeValueOutOfRange))
	}
	return mulDivRange(amount, pow10(scale), unitFactor[unit], rounding, fixedLimit), nil
}

// mulDivRange は a×b÷c を端数処理して、絶対値が limit 以上なら !RANGE。
func mulDivRange(a, b, c int64, mode int, limit int64) int64 {
	v, err := bizcore.MulDivLimit(a, b, c, mode, limit-1)
	if err != nil {
		// 答えの範囲の誤りは、この分野の番号（手本は結果を調べて VALUE_OUT_OF_RANGE を出す）にする
		if e, ok := bizcore.AsError(err); ok && e.Kind == bizcore.KindRange {
			panic(bz.RangeErr("結果が範囲の外です", CodeValueOutOfRange))
		}
		panic(err)
	}
	return v
}

// FormatFromUnit は単位つきの固定小数（value・小数点以下 scale 桁）を円にする。to_unit の逆。|value| ≥ 10^18・結果 ≥ 10^15 は !RANGE。
func FormatFromUnit(value int64, scale, unit, rounding int) (r int64, err error) {
	r, err = formatFromUnitRaw(value, scale, unit, rounding)
	if err != nil {
		err = comcodes.Look(err, lookFormatFromUnit, value, scale, unit, rounding)
	}
	return
}

// formatFromUnitRaw は FormatFromUnit の本体（エラーの文に「見る引数」を付ける前）。
func formatFromUnitRaw(value int64, scale, unit, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	checkEnum(unit, 6)
	bz.CheckRoundMode(rounding)
	bz.CheckLongArg(value)
	if scale < 0 || scale > 9 {
		panic(bz.Invalid("小数点以下の桁数が 0〜9 の外です", bizcore.CodeBadDigits))
	}
	if absI(value) >= fixedLimit {
		panic(bz.RangeErr("値が範囲の外です", CodeValueOutOfRange))
	}
	return mulDivRange(value, unitFactor[unit], pow10(scale), rounding, amountLimit), nil
}

// FixedRescale は固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE。
func FixedRescale(value int64, fromScale, toScale, rounding int) (r int64, err error) {
	r, err = fixedRescaleRaw(value, fromScale, toScale, rounding)
	if err != nil {
		err = comcodes.Look(err, lookFixedRescale, value, fromScale, toScale, rounding)
	}
	return
}

// fixedRescaleRaw は FixedRescale の本体（エラーの文に「見る引数」を付ける前）。
func fixedRescaleRaw(value int64, fromScale, toScale, rounding int) (r int64, err error) {
	defer bz.Catch(&err)
	bz.CheckRoundMode(rounding)
	bz.CheckLongArg(value)
	if fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18 {
		panic(bz.Invalid("小数点以下の桁数が 0〜18 の外です", CodeScaleOutOfRange))
	}
	if absI(value) >= fixedLimit {
		panic(bz.RangeErr("値が範囲の外です", CodeValueOutOfRange))
	}
	if toScale >= fromScale {
		return mulDivRange(value, pow10(toScale-fromScale), 1, rounding, fixedLimit), nil
	}
	return bz.RoundDiv(value, pow10(fromScale-toScale), rounding), nil // 10 以上で割るので、結果の絶対値は value より小さく範囲に入る
}
