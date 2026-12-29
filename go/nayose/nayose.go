package nayose

import (
	"strconv"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// flags（足し合わせて指定する）。
const (
	// Width は英数字・記号は半角、カナは全角にそろえる。
	Width = 1
	// Compat は囲み文字・単位記号・互換漢字などを分解する。
	Compat = 2
	// Kanji は旧字体・異体字を標準の字にする。
	Kanji = 4
	// Space は空白を取り除く。
	Space = 8
	// Case は英字を大文字にそろえる。
	Case = 16
	// Hyphen はハイフン・長音・ダッシュの類を 1 種類にそろえる。
	Hyphen = 32
	// Symbol は中黒・読点・括弧などの区切り記号を取り除く。
	Symbol = 64
	// KanaLoose はカナのゆれを吸収する。
	KanaLoose = 128
	// Standard は Width | Compat | Kanji | Space | Case | Hyphen。
	Standard = 63
	// Loose は全部。
	Loose = 255
)

// corpMode。
const (
	// CorpKeep は法人格をそのままにする。
	CorpKeep = 0
	// CorpRemove は法人格を取り除く。
	CorpRemove = 1
	// CorpUnify は法人格を正式名に統一する。
	CorpUnify = 2
)

// 法人格の位置（CompanyParts.Position）。
const (
	// PositionNone は法人格が無い。
	PositionNone = 0
	// PositionFront は名前の前（株式会社サンプル）。
	PositionFront = 1
	// PositionBack は名前の後ろ（サンプル株式会社）。
	PositionBack = 2
)

// CompanyParts は CompanyPartsOf の結果：法人格の種類（番号）・位置・本体。
type CompanyParts struct {
	// Type は法人格の種類の番号（tests/vectors/nayose_table_corp.tsv の id）。0 は法人格なし。
	Type int
	// Position は 0 なし、1 前、2 後。
	Position int
	// Body は法人格を除いた本体（Compat・Width・Kanji をかけ、前後の空白を取り除いた形）。
	Body string
}

type corpVariant struct {
	text []rune
	id   int
	pos  byte // 'A' 前にも後ろにも、'F' 前だけ、'B' 後ろだけ
}

var (
	compatMap  = map[rune][]rune{}
	wideMap    = map[rune]rune{}
	narrowMap  = map[rune]rune{}
	composeMap = map[[2]rune]rune{}
	kanjiMap   = map[rune]rune{}
	kanaFirst  = map[rune]rune{}
	kanaSmall  = map[rune]rune{}
	kanaVoice  = map[rune]rune{}
	symbols    = map[rune]bool{}
	hyphens    = map[rune]bool{}
	spaces     = map[rune]bool{}
	corpFormal = map[int][]rune{}
	corpVars   []corpVariant
)

func init() {
	for _, line := range compatTable {
		f := strings.Split(line, ";")
		cp := hexOne(f[0])
		to := hexList(f[2])
		switch f[1] {
		case "wide":
			wideMap[cp] = to[0]
		case "narrow":
			narrowMap[cp] = to[0]
		case "compose":
			composeMap[[2]rune{to[0], to[1]}] = cp
		default:
			compatMap[cp] = to
		}
	}
	for _, line := range kanjiTable {
		f := strings.Split(line, ";")
		kanjiMap[hexOne(f[0])] = hexOne(f[1])
	}
	for _, line := range kanaTable {
		f := strings.Split(line, ";")
		m := kanaVoice
		switch f[0] {
		case "first":
			m = kanaFirst
		case "small":
			m = kanaSmall
		}
		m[hexOne(f[1])] = hexOne(f[2])
	}
	for _, c := range "・･·、､。｡,，.．()（）[]［］{}｛｝「」｢｣『』【】〔〕〈〉《》" {
		symbols[c] = true
	}
	for _, c := range []rune{0x2D, 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212, 0xFF0D, 0x30FC, 0xFF70, 0x2500, 0x2501, 0xFE58, 0xFE63} {
		hyphens[c] = true
	}
	for _, c := range []rune{0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000} {
		spaces[c] = true
	}
	for c := rune(0x2000); c <= 0x200A; c++ {
		spaces[c] = true
	}
	for _, line := range corpTable {
		f := strings.Split(line, ";")
		id, err := strconv.Atoi(f[0])
		if err != nil {
			panic(err)
		}
		formal := hexList(f[1])
		corpFormal[id] = formal
		add := []corpVariant{{formal, id, 'A'}}
		if f[2] != "" {
			for _, sh := range strings.Split(f[2], "|") {
				add = append(add, corpVariant{wrap('(', hexList(sh), ')'), id, 'A'})
			}
		}
		if f[3] != "" {
			z := hexList(f[3])
			add = append(add, corpVariant{wrap(-1, z, ')'), id, 'F'}, corpVariant{wrap('(', z, -1), id, 'B'})
		}
		for _, v := range add {
			// 検出に使う形（Compat | Width | Kanji をかけたもの）
			corpVars = append(corpVars, corpVariant{normalizeRunes(v.text, Compat|Width|Kanji), v.id, v.pos})
		}
	}
}

// ------------------------------------------------------------ 部品

func hexOne(s string) rune {
	v, err := strconv.ParseInt(s, 16, 32)
	if err != nil {
		panic(err)
	}
	return rune(v)
}

func hexList(s string) []rune {
	if s == "" {
		return nil
	}
	p := strings.Split(s, " ")
	r := make([]rune, len(p))
	for i, x := range p {
		r[i] = hexOne(x)
	}
	return r
}

// wrap は前後に 1 文字ずつ付ける（-1 なら付けない）。
func wrap(before rune, mid []rune, after rune) []rune {
	r := make([]rune, 0, len(mid)+2)
	if before >= 0 {
		r = append(r, before)
	}
	r = append(r, mid...)
	if after >= 0 {
		r = append(r, after)
	}
	return r
}

func checkFlags(flags int) error {
	if flags < 0 || flags > 255 {
		return invalid("flags は 0〜255", CodeBadFlags)
	}
	return nil
}

func isKana(c rune) bool {
	return (c >= 0x3041 && c <= 0x3096) || (c >= 0x309D && c <= 0x309F) || (c >= 0x30A1 && c <= 0x30FA) ||
		(c >= 0x30FC && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F)
}

func isKanji(c rune) bool {
	return (c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) || (c >= 0xF900 && c <= 0xFAFF) ||
		(c >= 0x20000 && c <= 0x2FA1F) || c == 0x3005
}

// toRunes は文字列を符号位置の並びにする。不正な UTF-8 のバイトは U+FFFD になる。
func toRunes(s string) []rune { return []rune(s) }

// ------------------------------------------------------------ normalize_text

func compat(in []rune) []rune {
	out := make([]rune, 0, len(in))
	for _, c := range in {
		if to, ok := compatMap[c]; ok {
			out = append(out, to...)
		} else {
			out = append(out, c)
		}
	}
	return out
}

func width(in []rune) []rune {
	out := make([]rune, 0, len(in))
	for _, c := range in {
		if w, ok := wideMap[c]; ok {
			out = append(out, w)
			continue
		}
		m, ok := narrowMap[c]
		if !ok {
			out = append(out, c)
			continue
		}
		if (c == 0xFF9E || c == 0xFF9F) && len(out) > 0 {
			mark := rune(0x3099)
			if c == 0xFF9F {
				mark = 0x309A
			}
			if comp, ok := composeMap[[2]rune{out[len(out)-1], mark}]; ok {
				out[len(out)-1] = comp
				continue
			}
		}
		out = append(out, m)
	}
	return out
}

func kanji(in []rune) []rune {
	out := make([]rune, len(in))
	for i, c := range in {
		if n, ok := kanjiMap[c]; ok {
			out[i] = n
		} else {
			out[i] = c
		}
	}
	return out
}

func hyphen(in []rune) []rune {
	out := make([]rune, 0, len(in))
	for _, c := range in {
		if hyphens[c] {
			if len(out) > 0 && isKana(out[len(out)-1]) {
				out = append(out, 0x30FC)
			} else {
				out = append(out, '-')
			}
		} else {
			out = append(out, c)
		}
	}
	return out
}

func looseOne(c rune) rune {
	hira := (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E
	if hira {
		c += 0x60
	}
	for _, m := range []map[rune]rune{kanaFirst, kanaSmall, kanaVoice} {
		if v, ok := m[c]; ok {
			c = v
		}
	}
	if hira {
		c -= 0x60
	}
	return c
}

func loose(in []rune) []rune {
	out := make([]rune, 0, len(in))
	for _, c := range in {
		if c == 0x30FC || (c >= 0x3099 && c <= 0x309C) {
			continue
		}
		out = append(out, looseOne(c))
	}
	return out
}

func upper(in []rune) []rune {
	out := make([]rune, len(in))
	for i, c := range in {
		if (c >= 0x61 && c <= 0x7A) || (c >= 0xFF41 && c <= 0xFF5A) {
			c -= 0x20
		}
		out[i] = c
	}
	return out
}

func remove(in []rune, set map[rune]bool) []rune {
	out := make([]rune, 0, len(in))
	for _, c := range in {
		if !set[c] {
			out = append(out, c)
		}
	}
	return out
}

func normalizeRunes(cps []rune, flags int) []rune {
	if flags&Compat != 0 {
		cps = compat(cps)
	}
	if flags&Width != 0 {
		cps = width(cps)
	}
	if flags&Kanji != 0 {
		cps = kanji(cps)
	}
	if flags&Hyphen != 0 {
		cps = hyphen(cps)
	}
	if flags&KanaLoose != 0 {
		cps = loose(cps)
	}
	if flags&Symbol != 0 {
		cps = remove(cps, symbols)
	}
	if flags&Space != 0 {
		cps = remove(cps, spaces)
	}
	if flags&Case != 0 {
		cps = upper(cps)
	}
	return cps
}

// NormalizeText は汎用のそろえ。順番は Compat → Width → Kanji → Hyphen → KanaLoose → Symbol → Space → Case。
// flags が 0〜255 でないときは KindInvalid。
func NormalizeText(s string, flags int) (string, error) {
	r0, err := normalizeTextRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookNayoseNormalizeText, s, flags)
	}
	return r0, err
}

// normalizeTextRaw は NormalizeText の本体（エラーの文に「見る引数」を付ける前）。
func normalizeTextRaw(s string, flags int) (string, error) {
	if err := checkFlags(flags); err != nil {
		return "", err
	}
	return string(normalizeRunes(toRunes(s), flags)), nil
}

// StandardKanji は旧字体・異体字を標準の字に置き換えるだけ（Compat・Width はしない）。
func StandardKanji(s string) string {
	return string(kanji(toRunes(s)))
}

func trim(in []rune) []rune {
	a, b := 0, len(in)
	for a < b && spaces[in[a]] {
		a++
	}
	for b > a && spaces[in[b-1]] {
		b--
	}
	return in[a:b]
}

// ------------------------------------------------------------ 会社・法人

func hasPrefix(s, p []rune) bool {
	if len(p) > len(s) {
		return false
	}
	for i, c := range p {
		if s[i] != c {
			return false
		}
	}
	return true
}

func hasSuffix(s, p []rune) bool {
	if len(p) > len(s) {
		return false
	}
	off := len(s) - len(p)
	for i, c := range p {
		if s[off+i] != c {
			return false
		}
	}
	return true
}

// CompanyPartsOf は法人格の種類・位置・本体を返す（Java の companyParts）。
// 本体は Compat・Width・Kanji をかけ、前後の空白を取り除いた形。
func CompanyPartsOf(s string) CompanyParts {
	d := trim(normalizeRunes(toRunes(s), Compat|Width|Kanji))
	bestLen, bestID := -1, 0
	for _, v := range corpVars {
		if (v.pos == 'A' || v.pos == 'F') && hasPrefix(d, v.text) {
			if len(v.text) > bestLen || (len(v.text) == bestLen && v.id < bestID) {
				bestLen, bestID = len(v.text), v.id
			}
		}
	}
	if bestLen >= 0 {
		return CompanyParts{bestID, PositionFront, string(trim(d[bestLen:]))}
	}
	for _, v := range corpVars {
		if (v.pos == 'A' || v.pos == 'B') && hasSuffix(d, v.text) {
			if len(v.text) > bestLen || (len(v.text) == bestLen && v.id < bestID) {
				bestLen, bestID = len(v.text), v.id
			}
		}
	}
	if bestLen >= 0 {
		return CompanyParts{bestID, PositionBack, string(trim(d[:len(d)-bestLen]))}
	}
	return CompanyParts{0, PositionNone, string(d)}
}

// NormalizeCompany は会社・法人名のそろえ。corpMode が 1・2 のときは、法人格の検出のために
// 先に Compat・Width・Kanji をかける（flags に含まれていなくても本体に反映される）。
// corpMode は 0 そのまま、1 取り除く、2 統一表記（種類ごとの正式名）。
// flags・corpMode が範囲外のときは KindInvalid。
func NormalizeCompany(s string, flags, corpMode int) (string, error) {
	r0, err := normalizeCompanyRaw(s, flags, corpMode)
	if err != nil {
		err = comcodes.Look(err, lookNayoseNormalizeCompany, s, flags, corpMode)
	}
	return r0, err
}

// normalizeCompanyRaw は NormalizeCompany の本体（エラーの文に「見る引数」を付ける前）。
func normalizeCompanyRaw(s string, flags, corpMode int) (string, error) {
	if err := checkFlags(flags); err != nil {
		return "", err
	}
	if corpMode < 0 || corpMode > 2 {
		return "", invalid("corp_mode は 0〜2", comcodes.CodeBadEnum)
	}
	if corpMode == CorpKeep {
		return NormalizeText(s, flags)
	}
	p := CompanyPartsOf(s)
	body := p.Body
	if corpMode == CorpUnify && p.Type != 0 {
		formal := string(corpFormal[p.Type])
		if p.Position == PositionFront {
			body = formal + body
		} else {
			body += formal
		}
	}
	return NormalizeText(body, flags)
}

// ------------------------------------------------------------ 個人・カナ・住所

// NormalizePerson は個人の氏名のそろえ。前後の空白を取り除いてから NormalizeText と同じ処理をする。
func NormalizePerson(s string, flags int) (string, error) {
	r0, err := normalizePersonRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookNayoseNormalizePerson, s, flags)
	}
	return r0, err
}

// normalizePersonRaw は NormalizePerson の本体（エラーの文に「見る引数」を付ける前）。
func normalizePersonRaw(s string, flags int) (string, error) {
	if err := checkFlags(flags); err != nil {
		return "", err
	}
	return string(normalizeRunes(trim(toRunes(s)), flags)), nil
}

// NormalizeKana は読みのカナのそろえ。ひらがな→カタカナを行い、Width を必ず付けて NormalizeText と同じ処理をする。
func NormalizeKana(s string, flags int) (string, error) {
	r0, err := normalizeKanaRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookNayoseNormalizeKana, s, flags)
	}
	return r0, err
}

// normalizeKanaRaw は NormalizeKana の本体（エラーの文に「見る引数」を付ける前）。
func normalizeKanaRaw(s string, flags int) (string, error) {
	if err := checkFlags(flags); err != nil {
		return "", err
	}
	cps := toRunes(s)
	for i, c := range cps {
		if (c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E {
			cps[i] = c + 0x60
		}
	}
	return string(normalizeRunes(cps, flags|Width)), nil
}

const kNum = "〇一二三四五六七八九十百千"

func isKNum(c rune) bool { return strings.ContainsRune(kNum, c) }

func isDigit(c rune) bool { return c >= '0' && c <= '9' }

func isNoChar(c rune) bool { return c == 'の' || c == 'ノ' || c == '之' }

// has は t の i 番目から lit（文字列）が続くか。
func has(t []rune, i int, lit string) bool {
	l := []rune(lit)
	if i+len(l) > len(t) {
		return false
	}
	for k, c := range l {
		if t[i+k] != c {
			return false
		}
	}
	return true
}

func kdigit(c rune) int {
	for i, x := range []rune("〇一二三四五六七八九") {
		if x == c {
			return i
		}
	}
	return -1
}

func kunit(c rune) int {
	switch c {
	case '十':
		return 10
	case '百':
		return 100
	case '千':
		return 1000
	}
	return 0
}

// kanjiNumber は漢数字の並び → 数の文字列。位取り（十百千）が無ければ 1 字ずつ数字にする。決められなければ ok=false。
func kanjiNumber(t []rune, from, to int) (string, bool) {
	pos := false
	for i := from; i < to; i++ {
		if kunit(t[i]) != 0 {
			pos = true
		}
	}
	if !pos {
		var sb strings.Builder
		for i := from; i < to; i++ {
			sb.WriteString(strconv.Itoa(kdigit(t[i])))
		}
		return sb.String(), true
	}
	total, cur, last := 0, -1, 10000
	for i := from; i < to; i++ {
		c := t[i]
		u := kunit(c)
		if u == 0 {
			if cur != -1 {
				return "", false
			}
			cur = kdigit(c)
		} else {
			if u >= last {
				return "", false
			}
			m := cur
			if m == -1 {
				m = 1
			}
			total += m * u
			cur = -1
			last = u
		}
	}
	if cur != -1 {
		total += cur
	}
	return strconv.Itoa(total), true
}

func afterHyphen(out []rune) bool {
	k := len(out)
	for k > 0 && isDigit(out[k-1]) {
		k--
	}
	return k > 0 && out[k-1] == '-'
}

func addressRules(t []rune) []rune {
	// 1. 漢数字 → 算用数字（丁目・番地・番・号・階の直前だけ）
	out := make([]rune, 0, len(t))
	for i := 0; i < len(t); {
		if !isKNum(t[i]) {
			out = append(out, t[i])
			i++
			continue
		}
		j := i
		for j < len(t) && isKNum(t[j]) {
			j++
		}
		conv, ok := "", false
		n := len(out)
		afterNo := n >= 2 && isNoChar(out[n-1]) &&
			(out[n-2] == '番' ||
				(n >= 3 && out[n-3] == '丁' && out[n-2] == '目') ||
				(n >= 3 && out[n-3] == '番' && out[n-2] == '地'))
		if afterNo {
			conv, ok = kanjiNumber(t, i, j)
		} else if has(t, j, "丁目") || has(t, j, "番地") || has(t, j, "号") || has(t, j, "階") {
			conv, ok = kanjiNumber(t, i, j)
		} else if has(t, j, "番") && !(j-i == 1 && t[i] == '十') {
			if j+1 < len(t) && (isDigit(t[j+1]) || isKNum(t[j+1])) {
				conv, ok = kanjiNumber(t, i, j)
			}
		}
		if ok {
			out = append(out, []rune(conv)...)
		} else {
			out = append(out, t[i:j]...)
		}
		i = j
	}
	t = out
	// 2. 丁目・番地・番 → -、数字の「の」→ -、号を取る
	out = make([]rune, 0, len(t))
	for i := 0; i < len(t); {
		c := t[i]
		if i > 0 && isDigit(t[i-1]) {
			unit := ""
			switch {
			case has(t, i, "丁目"):
				unit = "丁目"
			case has(t, i, "番地"):
				unit = "番地"
			case has(t, i, "番"):
				unit = "番"
			}
			if unit != "" {
				k := i + len([]rune(unit))
				if k < len(t) && isDigit(t[k]) {
					out = append(out, '-')
					i = k
					continue
				}
				if k+1 < len(t) && isNoChar(t[k]) && isDigit(t[k+1]) {
					out = append(out, '-')
					i = k + 1
					continue
				}
			}
			if isNoChar(c) && i+1 < len(t) && isDigit(t[i+1]) {
				out = append(out, '-')
				i++
				continue
			}
			if c == '号' && (i+1 == len(t) || (t[i+1] != '室' && afterHyphen(out))) {
				i++
				continue
			}
		}
		out = append(out, c)
		i++
	}
	t = out
	// 3. ヶ・ケ・が、之・の・ノ（漢字にはさまれたとき）
	out = make([]rune, 0, len(t))
	for i, c := range t {
		prevK := i > 0 && isKanji(t[i-1])
		nextK := i+1 < len(t) && isKanji(t[i+1])
		switch {
		case c == 'ヶ' || c == 'ゖ':
			out = append(out, 'ケ')
		case c == 'が' && prevK && nextK:
			out = append(out, 'ケ')
		case isNoChar(c) && prevK && nextK:
			out = append(out, 'ノ')
		default:
			out = append(out, c)
		}
	}
	return out
}

// NormalizeAddress は住所のそろえ。Compat・Width・Hyphen を必ず付けて NormalizeText と同じ処理をし、
// 漢数字・丁目番地号・ヶ・ノ をそろえる。町字の辞書は使わない。
func NormalizeAddress(s string, flags int) (string, error) {
	r0, err := normalizeAddressRaw(s, flags)
	if err != nil {
		err = comcodes.Look(err, lookNayoseNormalizeAddress, s, flags)
	}
	return r0, err
}

// normalizeAddressRaw は NormalizeAddress の本体（エラーの文に「見る引数」を付ける前）。
func normalizeAddressRaw(s string, flags int) (string, error) {
	if err := checkFlags(flags); err != nil {
		return "", err
	}
	return string(addressRules(normalizeRunes(toRunes(s), flags|Width|Compat|Hyphen))), nil
}
