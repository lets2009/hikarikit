package textcheck

import (
	"strings"

	"mileage-techno.com/hikarikit/bizcore/bz"
	enc "mileage-techno.com/hikarikit/encoding"
	"mileage-techno.com/hikarikit/internal/comcodes"
)

const (
	spaceFull = 0x3000
	spaceHalf = 0x20
	bomChar   = rune(0xFEFF)
)

func zkana(o rune) bool { return (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE) } // 中黒 U+30FB は含めない
func hkana(o rune) bool { return o >= 0xFF66 && o <= 0xFF9F }
func hira(o rune) bool {
	return (o >= 0x3041 && o <= 0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC
}

func flagsOK(flags, mx int) {
	if flags < 0 || flags > mx {
		panic(bz.Invalid("flags が不正です", CodeBadFlags))
	}
}

func alnumCh(o rune, width int, letters bool) bool {
	half := (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)))
	full := (o >= 0xFF10 && o <= 0xFF19) || (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)))
	switch width {
	case 0:
		return half
	case 1:
		return full
	}
	return half || full
}

// code は CP932 の 2 バイトのコード（無い・1 バイト文字は ok=false）。
func code(c rune) (int, bool) {
	b, ok := enc.Cp932EncodeChar(c)
	if !ok || len(b) != 2 {
		return 0, false
	}
	return int(b[0])<<8 | int(b[1]), true
}

func level(c rune) int {
	if c < 0x80 || (c >= 0xFF61 && c <= 0xFF9F) {
		return 0
	}
	cd, ok := code(c)
	if !ok {
		return -1
	}
	lead, trail := cd>>8, cd&0xFF
	base := 0xC1
	if lead <= 0x9F {
		base = 0x81
	}
	row := (lead-base)*2 + 1
	if trail >= 0x9F {
		row++
	}
	switch {
	case row >= 1 && row <= 8:
		return 1
	case row >= 16 && row <= 47:
		return 2
	case row >= 48 && row <= 84:
		return 3
	}
	return 4
}

func inList(o rune, xs ...rune) bool {
	for _, x := range xs {
		if o == x {
			return true
		}
	}
	return false
}

func isInvisible(o rune) bool {
	switch {
	case o == 0xAD || o == 0x061C || o == 0x180E || o == 0xFEFF:
		return true
	case o >= 0x200B && o <= 0x200F, o >= 0x202A && o <= 0x202E, o >= 0x2060 && o <= 0x2064, o >= 0x2066 && o <= 0x206F:
		return true
	}
	return false
}

func isCtl(o rune, flags int) bool {
	if flags&1 != 0 && ((o >= 0 && o <= 0x1F && !inList(o, 9, 10, 13)) || o == 0x7F || (o >= 0x80 && o <= 0x9F)) {
		return true
	}
	if flags&2 != 0 && inList(o, 9, 10, 13) {
		return true
	}
	if flags&4 != 0 && isInvisible(o) {
		return true
	}
	if flags&8 != 0 && ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD)) {
		return true
	}
	return false
}

func allDigits(s []rune) bool {
	for _, c := range s {
		if c < '0' || c > '9' {
			return false
		}
	}
	return true
}

func postalDigits(s string, style int) ([]rune, bool) {
	if style < 0 || style > 2 {
		panic(bz.Invalid("形の番号が不正です", comcodes.CodeBadEnum))
	}
	r := []rune(s)
	var d []rune
	switch {
	case len(r) == 8 && r[3] == '-' && (style == 0 || style == 2):
		d = append(append(d, r[:3]...), r[4:]...)
	case len(r) == 7 && (style == 1 || style == 2):
		d = r
	default:
		return nil, false
	}
	if !allDigits(d) {
		return nil, false
	}
	return d, true
}

const atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~"
const labelSet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-"

// KindIsZenkakuKana は全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す。
func KindIsZenkakuKana(s string, flags int) (r bool, err error) {
	r, err = kindIsZenkakuKanaRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookKindIsZenkakuKana, s, flags)
	}
	return
}

// kindIsZenkakuKanaRaw は KindIsZenkakuKana の本体（エラーの文に「見る引数」を付ける前）。
func kindIsZenkakuKanaRaw(s string, flags int) (r bool, err error) {
	defer bz.Catch(&err)
	flagsOK(flags, 3)
	if s == "" {
		return false, nil
	}
	for _, o := range s {
		switch {
		case zkana(o):
		case flags&1 != 0 && (o == spaceFull || o == spaceHalf):
		case flags&2 != 0 && o == 0x30FB:
		default:
			return false, nil
		}
	}
	return true, nil
}

// KindIsHankakuKana は全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）。
func KindIsHankakuKana(s string, flags int) (r bool, err error) {
	r, err = kindIsHankakuKanaRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookKindIsHankakuKana, s, flags)
	}
	return
}

// kindIsHankakuKanaRaw は KindIsHankakuKana の本体（エラーの文に「見る引数」を付ける前）。
func kindIsHankakuKanaRaw(s string, flags int) (r bool, err error) {
	defer bz.Catch(&err)
	flagsOK(flags, 7)
	if s == "" {
		return false, nil
	}
	for _, o := range s {
		switch {
		case hkana(o):
		case flags&1 != 0 && o == spaceHalf:
		case flags&2 != 0 && o == 0xFF65:
		case flags&4 != 0 && o >= 0xFF61 && o <= 0xFF64:
		default:
			return false, nil
		}
	}
	return true, nil
}

// KindIsHiragana は全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）。
func KindIsHiragana(s string, flags int) (r bool, err error) {
	r, err = kindIsHiraganaRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookKindIsHiragana, s, flags)
	}
	return
}

// kindIsHiraganaRaw は KindIsHiragana の本体（エラーの文に「見る引数」を付ける前）。
func kindIsHiraganaRaw(s string, flags int) (r bool, err error) {
	defer bz.Catch(&err)
	flagsOK(flags, 3)
	if s == "" {
		return false, nil
	}
	for _, o := range s {
		switch {
		case hira(o):
		case flags&1 != 0 && (o == spaceFull || o == spaceHalf):
		case flags&2 != 0 && o == 0x30FB:
		default:
			return false, nil
		}
	}
	return true, nil
}

func isAlnum(s string, width int, letters bool) bool {
	if width < 0 || width > 2 {
		panic(bz.Invalid("幅の番号が不正です", comcodes.CodeBadEnum))
	}
	if s == "" {
		return false
	}
	for _, c := range s {
		if !alnumCh(c, width, letters) {
			return false
		}
	}
	return true
}

// KindIsAlnum は英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも。
func KindIsAlnum(s string, width int) (r bool, err error) {
	r, err = kindIsAlnumRaw(s, width)
	if err != nil {
		err = comcodes.Look(err, lookKindIsAlnum, s, width)
	}
	return
}

// kindIsAlnumRaw は KindIsAlnum の本体（エラーの文に「見る引数」を付ける前）。
func kindIsAlnumRaw(s string, width int) (r bool, err error) {
	defer bz.Catch(&err)
	return isAlnum(s, width, true), nil
}

// KindIsDigits は数字だけ。width は KindIsAlnum と同じ。
func KindIsDigits(s string, width int) (r bool, err error) {
	r, err = kindIsDigitsRaw(s, width)
	if err != nil {
		err = comcodes.Look(err, lookKindIsDigits, s, width)
	}
	return
}

// kindIsDigitsRaw は KindIsDigits の本体（エラーの文に「見る引数」を付ける前）。
func kindIsDigitsRaw(s string, width int) (r bool, err error) {
	defer bz.Catch(&err)
	return isAlnum(s, width, false), nil
}

// KindFindPlatformDependent は機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1。
func KindFindPlatformDependent(s string) (r int64, err error) {
	defer bz.Catch(&err)
	for i, c := range []rune(s) {
		if cd, ok := code(c); ok {
			if h := cd >> 8; h == 0x87 || h == 0xFA || h == 0xFB || h == 0xFC {
				return int64(i), nil
			}
		}
	}
	return -1, nil
}

// KindJisLevel は 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。
// 1 文字でなければ !INVALID。
func KindJisLevel(ch string) (r int, err error) {
	r, err = kindJisLevelRaw(ch)
	if err != nil {
		err = comcodes.Look(err, lookKindJisLevel, ch)
	}
	return
}

// kindJisLevelRaw は KindJisLevel の本体（エラーの文に「見る引数」を付ける前）。
func kindJisLevelRaw(ch string) (r int, err error) {
	defer bz.Catch(&err)
	rs := []rune(ch)
	if len(rs) != 1 {
		panic(bz.Invalid("1 文字ではありません", CodeNotOneChar))
	}
	return level(rs[0]), nil
}

// KindIsJisX0208 は全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。
// singleByte が true なら半角（ASCII・半角カナ）も許す。
func KindIsJisX0208(s string, maxLevel int, singleByte bool) (r bool, err error) {
	r, err = kindIsJisX0208Raw(s, maxLevel, singleByte)
	if err != nil {
		err = comcodes.Look(err, lookKindIsJisX0208, s, maxLevel, singleByte)
	}
	return
}

// kindIsJisX0208Raw は KindIsJisX0208 の本体（エラーの文に「見る引数」を付ける前）。
func kindIsJisX0208Raw(s string, maxLevel int, singleByte bool) (r bool, err error) {
	defer bz.Catch(&err)
	if maxLevel != 1 && maxLevel != 2 {
		panic(bz.Invalid("水準が不正です", CodeBadLevel))
	}
	if s == "" {
		return false, nil
	}
	for _, c := range s {
		switch lv := level(c); lv {
		case 0:
			if !singleByte {
				return false, nil
			}
		case 1, 2:
		case 3:
			if maxLevel < 2 {
				return false, nil
			}
		default:
			return false, nil
		}
	}
	return true, nil
}

// KindFindNonbmp は U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1。
func KindFindNonbmp(s string) (r int64, err error) {
	defer bz.Catch(&err)
	for i, c := range []rune(s) {
		if c >= 0x10000 {
			return int64(i), nil
		}
	}
	return -1, nil
}

// KindCountNonbmp は U+10000 以上の字の数。
func KindCountNonbmp(s string) (r int64, err error) {
	defer bz.Catch(&err)
	var n int64
	for _, c := range s {
		if c >= 0x10000 {
			n++
		}
	}
	return n, nil
}

// KindFindControl は flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1。
func KindFindControl(s string, flags int) (r int64, err error) {
	r, err = kindFindControlRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookKindFindControl, s, flags)
	}
	return
}

// kindFindControlRaw は KindFindControl の本体（エラーの文に「見る引数」を付ける前）。
func kindFindControlRaw(s string, flags int) (r int64, err error) {
	defer bz.Catch(&err)
	flagsOK(flags, 15)
	for i, c := range []rune(s) {
		if isCtl(c, flags) {
			return int64(i), nil
		}
	}
	return -1, nil
}

// KindIsPostalCode は半角数字 3 桁＋4 桁。style 0 123-4567・1 1234567・2 どちらでも。実在は調べない。
func KindIsPostalCode(s string, style int) (r bool, err error) {
	r, err = kindIsPostalCodeRaw(s, style)
	if err != nil {
		err = comcodes.Look(err, lookKindIsPostalCode, s, style)
	}
	return
}

// kindIsPostalCodeRaw は KindIsPostalCode の本体（エラーの文に「見る引数」を付ける前）。
func kindIsPostalCodeRaw(s string, style int) (r bool, err error) {
	defer bz.Catch(&err)
	_, ok := postalDigits(s, style)
	return ok, nil
}

// KindFormatPostalCode はどちらの形も受けて、hyphen が true なら 123-4567、false なら 1234567。形が違えば !INVALID。
func KindFormatPostalCode(s string, hyphen bool) (r string, err error) {
	r, err = kindFormatPostalCodeRaw(s, hyphen)
	if err != nil {
		err = comcodes.Look(err, lookKindFormatPostalCode, s, hyphen)
	}
	return
}

// kindFormatPostalCodeRaw は KindFormatPostalCode の本体（エラーの文に「見る引数」を付ける前）。
func kindFormatPostalCodeRaw(s string, hyphen bool) (r string, err error) {
	defer bz.Catch(&err)
	d, ok := postalDigits(s, 2)
	if !ok {
		panic(bz.Invalid("郵便番号の形ではありません", CodeBadPostalFormat))
	}
	if hyphen {
		return string(d[:3]) + "-" + string(d[3:]), nil
	}
	return string(d), nil
}

// KindIsEmail は実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す。
func KindIsEmail(s string, legacy bool) (r bool, err error) {
	defer bz.Catch(&err)
	if strings.Count(s, "@") != 1 || len([]rune(s)) > 254 {
		return false, nil
	}
	i := strings.Index(s, "@")
	local, domain := []rune(s[:i]), []rune(s[i+1:])
	if len(local) < 1 || len(local) > 64 || len(domain) < 1 || len(domain) > 253 {
		return false, nil
	}
	for _, c := range local {
		if c != '.' && !strings.ContainsRune(atext, c) {
			return false, nil
		}
	}
	ls := string(local)
	if !legacy && (local[0] == '.' || local[len(local)-1] == '.' || strings.Contains(ls, "..")) {
		return false, nil
	}
	labels := strings.Split(string(domain), ".")
	if len(labels) < 2 {
		return false, nil
	}
	for _, lb := range labels {
		lr := []rune(lb)
		if len(lr) < 1 || len(lr) > 63 || lr[0] == '-' || lr[len(lr)-1] == '-' {
			return false, nil
		}
		for _, c := range lr {
			if !strings.ContainsRune(labelSet, c) {
				return false, nil
			}
		}
	}
	return !allDigits([]rune(labels[len(labels)-1])), nil
}

// KindIsKanaName はカナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。
// sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも。
func KindIsKanaName(s string, kind, sep int) (r bool, err error) {
	r, err = kindIsKanaNameRaw(s, kind, sep)
	if err != nil {
		err = comcodes.Look(err, lookKindIsKanaName, s, kind, sep)
	}
	return
}

// kindIsKanaNameRaw は KindIsKanaName の本体（エラーの文に「見る引数」を付ける前）。
func kindIsKanaNameRaw(s string, kind, sep int) (r bool, err error) {
	defer bz.Catch(&err)
	if kind < 0 || kind > 2 || sep < 0 || sep > 2 {
		panic(bz.Invalid("種類・区切りの番号が不正です", comcodes.CodeBadEnum))
	}
	ok := []func(rune) bool{zkana, hkana, hira}[kind]
	part := func(p []rune) bool {
		if len(p) == 0 {
			return false
		}
		for _, c := range p {
			if !ok(c) {
				return false
			}
		}
		return true
	}
	rs := []rune(s)
	var spaces []int
	for i, c := range rs {
		if c == spaceHalf || c == spaceFull {
			spaces = append(spaces, i)
		}
	}
	if len(spaces) == 0 {
		return (sep == 1 || sep == 2) && part(rs), nil
	}
	if len(spaces) != 1 || sep == 1 {
		return false, nil
	}
	i := spaces[0]
	return part(rs[:i]) && part(rs[i+1:]), nil
}

// ---------------------------------------------------------------- 文字の整え

func isWS(o rune, scope int) bool {
	if scope == 0 {
		return o == 0x20 || o == 0x3000 || o == 0xA0 || o == 0x09
	}
	switch {
	case o >= 0x09 && o <= 0x0D, o == 0x20, o == 0x85, o == 0xA0, o == 0x1680, o == 0x2028, o == 0x2029, o == 0x202F, o == 0x205F, o == 0x3000:
		return true
	case o >= 0x2000 && o <= 0x200A:
		return true
	}
	return false
}

func checkScope(scope int) {
	if scope != 0 && scope != 1 {
		panic(bz.Invalid("空白の範囲の番号が不正です", comcodes.CodeBadEnum))
	}
}

// CleanTrim は前後の空白を取り除く。scope 0 空白類（U+0020・U+3000・U+00A0・タブ）・1 Unicode の White_Space 全部。mode 0 両端・1 前だけ・2 後ろだけ。
func CleanTrim(s string, scope, mode int) (r string, err error) {
	r, err = cleanTrimRaw(s, scope, mode)
	if err != nil {
		err = comcodes.Look(err, lookCleanTrim, s, scope, mode)
	}
	return
}

// cleanTrimRaw は CleanTrim の本体（エラーの文に「見る引数」を付ける前）。
func cleanTrimRaw(s string, scope, mode int) (r string, err error) {
	defer bz.Catch(&err)
	checkScope(scope)
	if mode < 0 || mode > 2 {
		panic(bz.Invalid("取り除く側の番号が不正です", comcodes.CodeBadEnum))
	}
	rs := []rune(s)
	a, b := 0, len(rs)
	if mode == 0 || mode == 1 {
		for a < b && isWS(rs[a], scope) {
			a++
		}
	}
	if mode == 0 || mode == 2 {
		for b > a && isWS(rs[b-1], scope) {
			b--
		}
	}
	return string(rs[a:b]), nil
}

// CleanSqueezeSpaces は空白の並びを 1 つにする。keep 0 半角空白にする・1 並びの最初の文字を残す。
func CleanSqueezeSpaces(s string, scope, keep int) (r string, err error) {
	r, err = cleanSqueezeSpacesRaw(s, scope, keep)
	if err != nil {
		err = comcodes.Look(err, lookCleanSqueezeSpaces, s, scope, keep)
	}
	return
}

// cleanSqueezeSpacesRaw は CleanSqueezeSpaces の本体（エラーの文に「見る引数」を付ける前）。
func cleanSqueezeSpacesRaw(s string, scope, keep int) (r string, err error) {
	defer bz.Catch(&err)
	checkScope(scope)
	if keep != 0 && keep != 1 {
		panic(bz.Invalid("残し方の番号が不正です", comcodes.CodeBadEnum))
	}
	rs := []rune(s)
	var out []rune
	for i := 0; i < len(rs); {
		if isWS(rs[i], scope) {
			j := i
			for j < len(rs) && isWS(rs[j], scope) {
				j++
			}
			if keep == 0 {
				out = append(out, ' ')
			} else {
				out = append(out, rs[i])
			}
			i = j
		} else {
			out = append(out, rs[i])
			i++
		}
	}
	return string(out), nil
}

// CleanNormalizeNewline は CRLF・LF・CR を style（0 CRLF・1 LF・2 CR）にそろえる。U+2028・U+0085・VT・FF は改行として扱わない。
func CleanNormalizeNewline(s string, style int) (r string, err error) {
	r, err = cleanNormalizeNewlineRaw(s, style)
	if err != nil {
		err = comcodes.Look(err, lookCleanNormalizeNewline, s, style)
	}
	return
}

// cleanNormalizeNewlineRaw は CleanNormalizeNewline の本体（エラーの文に「見る引数」を付ける前）。
func cleanNormalizeNewlineRaw(s string, style int) (r string, err error) {
	defer bz.Catch(&err)
	if style < 0 || style > 2 {
		panic(bz.Invalid("改行の番号が不正です", comcodes.CodeBadEnum))
	}
	nl := []string{"\r\n", "\n", "\r"}[style]
	rs := []rune(s)
	var b strings.Builder
	for i := 0; i < len(rs); {
		switch rs[i] {
		case '\r':
			b.WriteString(nl)
			if i+1 < len(rs) && rs[i+1] == '\n' {
				i += 2
			} else {
				i++
			}
		case '\n':
			b.WriteString(nl)
			i++
		default:
			b.WriteRune(rs[i])
			i++
		}
	}
	return b.String(), nil
}

// CleanHasBom は先頭が U+FEFF か。
func CleanHasBom(s string) (r bool, err error) {
	defer bz.Catch(&err)
	return strings.HasPrefix(s, string(bomChar)), nil
}

// CleanStripBom は先頭の U+FEFF を 1 つだけ取り除く。
func CleanStripBom(s string) (r string, err error) {
	defer bz.Catch(&err)
	return strings.TrimPrefix(s, string(bomChar)), nil
}

// CleanAddBom は先頭が U+FEFF でなければ付ける。
func CleanAddBom(s string) (r string, err error) {
	defer bz.Catch(&err)
	if strings.HasPrefix(s, string(bomChar)) {
		return s, nil
	}
	return string(bomChar) + s, nil
}

// CleanRemoveControl は KindFindControl と同じ種類の文字を取り除く。
func CleanRemoveControl(s string, flags int) (r string, err error) {
	r, err = cleanRemoveControlRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookCleanRemoveControl, s, flags)
	}
	return
}

// cleanRemoveControlRaw は CleanRemoveControl の本体（エラーの文に「見る引数」を付ける前）。
func cleanRemoveControlRaw(s string, flags int) (r string, err error) {
	defer bz.Catch(&err)
	flagsOK(flags, 15)
	var out []rune
	for _, c := range s {
		if !isCtl(c, flags) {
			out = append(out, c)
		}
	}
	return string(out), nil
}
