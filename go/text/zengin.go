package text

import (
	"fmt"
	"sort"
	"strings"

	"mileage-techno.com/hikarikit/internal/comcodes"
)

// Error は文字モジュールのエラー。Index は変換できなかった文字の位置（コードポイント単位・0 始まり）。
type Error struct {
	Index   int
	Message string
	Code    string
}

// Error はエラーの文を返す。番号があれば、文の先頭に「[HK-TEXT-0001] 」が付いている。
func (e *Error) Error() string { return e.Message }

// ErrorCode はエラー番号（`HK-TEXT-0001` など。一覧は docs/error-codes.md）。番号が無ければ空文字。
func (e *Error) ErrorCode() string { return e.Code }

func newError(index int, msg, code string) *Error {
	if code != "" {
		msg = "[" + code + "] " + msg
	}
	return &Error{Index: index, Message: msg, Code: code}
}

const (
	smallFull = "ァィゥェォッャュョヮヵヶヰヱ"
	largeFull = "アイウエオツヤユヨワカケイエ"
	smallHalf = "ｧｨｩｪｫｯｬｭｮ"
	largeHalf = "ｱｲｳｴｵﾂﾔﾕﾖ"
	dashes    = "ーｰ-‐‑–—―−"
)

var (
	smallFullRunes = []rune(smallFull)
	largeFullRunes = []rune(largeFull)
	smallHalfRunes = []rune(smallHalf)
	largeHalfRunes = []rune(largeHalf)
)

func indexRune(rs []rune, c rune) int {
	for i, r := range rs {
		if r == c {
			return i
		}
	}
	return -1
}

// ToZengin は全銀フォーマット（総合振込・給与振込など）の口座名義・依頼人名に使う半角カナにする。
//
// 使える文字は全銀協「全銀コード便覧」付録のデータレコードの文字：
// 数字・英大文字・半角カナ（ｦ を含む）・ﾞﾟ・( ) - . と空白。
// ext を true にすると EDI 情報などで使える \（円記号）/ ｢ ｣ も通す（銀行によっては使えない）。
//
//   - 全角英数・ひらがな・全角カナ → 半角。英小文字 → 大文字。
//   - 小さい字は大きい字に（ｯ → ﾂ、ｬ → ﾔ、ヮ → ﾜ、ヵ → ｶ など）。ヰ → ｲ、ヱ → ｴ。
//   - 長音・ハイフン類（ー ｰ ‐ − – — ― －）→ -。中黒（・ ･）→ .
//   - それ以外の文字（漢字・、 。 , & など）は *Error。位置は Index で分かる。
func ToZengin(s string, ext bool) (string, error) {
	r0, err := toZenginRaw(s, ext)
	if err != nil {
		err = comcodes.Look(err, lookZenginToZengin, s, ext)
	}
	return r0, err
}

// toZenginRaw は ToZengin の本体（エラーの文に「見る引数」を付ける前）。
func toZenginRaw(s string, ext bool) (string, error) {
	return convert(s, ext, 0)
}

// ToZenginBytes は ToZengin の結果を JIS X 0201（Shift_JIS の 1 バイト文字）のバイト列で返す。
func ToZenginBytes(s string, ext bool) ([]byte, error) {
	r0, err := toZenginBytesRaw(s, ext)
	if err != nil {
		err = comcodes.Look(err, lookZenginToZenginBytes, s, ext)
	}
	return r0, err
}

// toZenginBytesRaw は ToZenginBytes の本体（エラーの文に「見る引数」を付ける前）。
func toZenginBytesRaw(s string, ext bool) ([]byte, error) {
	z, err := ToZengin(s, ext)
	if err != nil {
		return nil, err
	}
	b := make([]byte, 0, len(z))
	for _, c := range z {
		if c < 0x80 {
			b = append(b, byte(c))
		} else {
			b = append(b, byte(c-0xFF61+0xA1))
		}
	}
	return b, nil
}

func convert(s string, ext bool, offset int) (string, error) {
	var sb strings.Builder
	for idx, c := range []rune(s) {
		if c >= 0xFF01 && c <= 0xFF5E {
			c -= 0xFEE0
		} else if c == 0x3000 {
			c = ' '
		}
		if c >= 'a' && c <= 'z' {
			c -= 0x20
		}
		c = hiraToKata(c)
		if strings.ContainsRune(dashes, c) {
			sb.WriteByte('-')
			continue
		}
		if c == 0x30FB || c == 0xFF65 {
			sb.WriteByte('.')
			continue
		}
		if c == '\\' || c == 0xA5 || c == 0xFFE5 {
			if !ext {
				return "", invalid(offset+idx, c)
			}
			sb.WriteByte('\\')
			continue
		}
		if c == 0x300C {
			c = 0xFF62
		} else if c == 0x300D {
			c = 0xFF63
		}
		// 全角カナ: 大きい字にしてから半角へ
		var seq string
		switch c {
		case 0x30F8:
			seq = "ｲﾞ" // ヸ
		case 0x30F9:
			seq = "ｴﾞ" // ヹ
		default:
			if k := indexRune(smallFullRunes, c); k >= 0 {
				c = largeFullRunes[k]
			}
			if h, ok := halfKana(c); ok {
				seq = h
			} else {
				seq = string(c)
			}
		}
		for _, x := range seq {
			if k := indexRune(smallHalfRunes, x); k >= 0 {
				x = largeHalfRunes[k]
			}
			if !allowed(x, ext) {
				return "", invalid(offset+idx, c)
			}
			sb.WriteRune(x)
		}
	}
	return sb.String(), nil
}

func allowed(x rune, ext bool) bool {
	if (x >= '0' && x <= '9') || (x >= 'A' && x <= 'Z') {
		return true
	}
	if x == ' ' || x == '(' || x == ')' || x == '-' || x == '.' {
		return true
	}
	if x >= 0xFF66 && x <= 0xFF9F && x != 0xFF70 {
		return true // ｦ〜ﾝ ﾞ ﾟ（小さい字は先に大きくしてある。ｰ は - にしてある）
	}
	return ext && (x == '\\' || x == '/' || x == 0xFF62 || x == 0xFF63)
}

func invalid(index int, c rune) error {
	return newError(index, fmt.Sprintf("全銀フォーマットで使えない文字です: 位置 %d 「%c」", index, c), CodeCharNotZengin)
}

// ---- 口座名義の略語 --------------------------------------------------

// Category は略語の種類。
type Category int

const (
	// Corp は法人略語（株式会社 → ｶ など）。かっこを付ける。
	Corp Category = iota
	// Office は営業所略語（営業所 → ｴｲ など）。かっこを付ける。
	Office
	// Business は事業略語（生命保険 → ｾｲﾒｲ など）。かっこを付けない。
	Business
)

// Abbreviation は略語表の 1 行。
type Abbreviation struct {
	// Category は略語の種類。
	Category Category
	// Name は正式名称（漢字）。
	Name string
	// Kana は略語（半角カナ）。
	Kana string
}

var abbreviationTable = []struct {
	cat  Category
	name string
	kana string
}{
	{Corp, "株式会社", "カ"},
	{Corp, "有限会社", "ユ"},
	{Corp, "合名会社", "メ"},
	{Corp, "合資会社", "シ"},
	{Corp, "合同会社", "ド"},
	{Corp, "医療法人", "イ"},
	{Corp, "医療法人社団", "イ"},
	{Corp, "医療法人財団", "イ"},
	{Corp, "社会医療法人", "イ"},
	{Corp, "財団法人", "ザイ"},
	{Corp, "一般財団法人", "ザイ"},
	{Corp, "公益財団法人", "ザイ"},
	{Corp, "社団法人", "シヤ"},
	{Corp, "一般社団法人", "シヤ"},
	{Corp, "公益社団法人", "シヤ"},
	{Corp, "宗教法人", "シユウ"},
	{Corp, "学校法人", "ガク"},
	{Corp, "社会福祉法人", "フク"},
	{Corp, "更生保護法人", "ホゴ"},
	{Corp, "相互会社", "ソ"},
	{Corp, "特定非営利活動法人", "トクヒ"},
	{Corp, "独立行政法人", "ドク"},
	{Corp, "地方独立行政法人", "チドク"},
	{Corp, "中期目標管理法人", "モク"},
	{Corp, "国立研究開発法人", "ケン"},
	{Corp, "行政執行法人", "シツ"},
	{Corp, "弁護士法人", "ベン"},
	{Corp, "有限責任中間法人", "チユウ"},
	{Corp, "無限責任中間法人", "チユウ"},
	{Corp, "行政書士法人", "ギヨ"},
	{Corp, "司法書士法人", "シホウ"},
	{Corp, "税理士法人", "ゼイ"},
	{Corp, "国立大学法人", "ダイ"},
	{Corp, "公立大学法人", "ダイ"},
	{Corp, "農事組合法人", "ノウ"},
	{Corp, "管理組合法人", "カンリ"},
	{Corp, "社会保険労務士法人", "ロウム"},
	{Office, "営業所", "エイ"},
	{Office, "出張所", "シユツ"},
	{Business, "連合会", "レン"},
	{Business, "共済組合", "キヨウサイ"},
	{Business, "協同組合", "キヨウクミ"},
	{Business, "生命保険", "セイメイ"},
	{Business, "海上火災保険", "カイジヨウ"},
	{Business, "火災海上保険", "カサイ"},
	{Business, "健康保険組合", "ケンポ"},
	{Business, "国民健康保険組合", "コクホ"},
	{Business, "国民健康保険団体連合会", "コクホレン"},
	{Business, "社会保険診療報酬支払基金", "シヤホ"},
	{Business, "厚生年金基金", "コウネン"},
	{Business, "従業員組合", "ジユウクミ"},
	{Business, "労働組合", "ロウクミ"},
	{Business, "生活協同組合", "セイキヨウ"},
	{Business, "食糧販売協同組合", "シヨクハンキヨウ"},
	{Business, "国家公務員共済組合連合会", "コクキヨウレン"},
	{Business, "農業協同組合連合会", "ノウキヨウレン"},
	{Business, "経済農業協同組合連合会", "ケイザイレン"},
	{Business, "共済農業協同組合連合会", "キヨウサイレン"},
	{Business, "漁業協同組合", "ギヨキヨウ"},
	{Business, "漁業協同組合連合会", "ギヨレン"},
	{Business, "公共職業安定所", "シヨクアン"},
	{Business, "社会福祉協議会", "シヤキヨウ"},
	{Business, "特別養護老人ホーム", "トクヨウ"},
	{Business, "有限責任事業組合", "ユウクミ"},
}

var abbreviations, abbreviationsByLength = func() ([]Abbreviation, []Abbreviation) {
	list := make([]Abbreviation, 0, len(abbreviationTable))
	for _, r := range abbreviationTable {
		k, err := convert(r.kana, false, 0)
		if err != nil {
			panic(err)
		}
		list = append(list, Abbreviation{Category: r.cat, Name: r.name, Kana: k})
	}
	sorted := append([]Abbreviation(nil), list...)
	// 長い名称から順に（「医療法人社団」を「医療法人」より先に見る）
	sort.SliceStable(sorted, func(i, j int) bool {
		return len([]rune(sorted[i].Name)) > len([]rune(sorted[j].Name))
	})
	return list, sorted
}()

// Abbreviations は略語表（ゆうちょ銀行が公開している他金融機関あて振込の略語）。
func Abbreviations() []Abbreviation {
	return append([]Abbreviation(nil), abbreviations...)
}

// FindAbbreviation は正式名称（漢字）から略語を探す。無ければ ok=false。
func FindAbbreviation(name string) (a Abbreviation, ok bool) {
	for _, x := range abbreviations {
		if x.Name == name {
			return x, true
		}
	}
	return Abbreviation{}, false
}

func isSpace(c rune) bool { return c == ' ' || c == 0x3000 }

// AccountName は口座名義を作る。名前の中の漢字の法人の種類名（株式会社・営業所・生命保険 など）を略語にし、
// 残りは全銀カナにする。
//
//	株式会社ユウチヨシヨウジ                → ｶ)ﾕｳﾁﾖｼﾖｳｼﾞ
//	ユウチヨシヨウジ株式会社トウキヨウ営業所  → ﾕｳﾁﾖｼﾖｳｼﾞ(ｶ)ﾄｳｷﾖｳ(ｴｲ
//
// 法人略語・営業所略語は先頭なら「ｶ)」、途中なら「(ｶ)」、末尾なら「(ｶ」。事業略語はかっこを付けない。
// 略語に隣り合う空白と、前後の空白は取り除く。同じ種類の略語が 2 回出たら *Error。
// 漢字の名称（商事 など）が残っていても *Error（名称部分はカナで渡す）。
func AccountName(s string, ext bool) (string, error) {
	r0, err := accountNameRaw(s, ext)
	if err != nil {
		err = comcodes.Look(err, lookZenginAccountName, s, ext)
	}
	return r0, err
}

// accountNameRaw は AccountName の本体（エラーの文に「見る引数」を付ける前）。
func accountNameRaw(s string, ext bool) (string, error) {
	cps := []rune(s)
	start, end := 0, len(cps)
	for start < end && isSpace(cps[start]) {
		start++
	}
	for end > start && isSpace(cps[end-1]) {
		end--
	}
	var out strings.Builder
	used := map[Category]bool{}
	bufStart := start
	afterAbbrev := false
	i := start
	for i < end {
		var hit *Abbreviation
		for k := range abbreviationsByLength {
			if matches(cps, i, end, abbreviationsByLength[k].Name) {
				hit = &abbreviationsByLength[k]
				break
			}
		}
		if hit == nil {
			i++
			continue
		}
		if used[hit.Category] {
			return "", newError(i, fmt.Sprintf("同じ種類の略語が 2 回あります: 位置 %d 「%s」", i, hit.Name), CodeDuplicateAbbreviation)
		}
		used[hit.Category] = true
		if err := appendText(&out, cps, bufStart, i, afterAbbrev, true, ext); err != nil {
			return "", err
		}
		n := len([]rune(hit.Name))
		head := i == start
		tail := i+n == end
		switch {
		case hit.Category == Business:
			out.WriteString(hit.Kana)
		case head:
			out.WriteString(hit.Kana + ")")
		case tail:
			out.WriteString("(" + hit.Kana)
		default:
			out.WriteString("(" + hit.Kana + ")")
		}
		i += n
		bufStart = i
		afterAbbrev = true
	}
	if err := appendText(&out, cps, bufStart, end, afterAbbrev, false, ext); err != nil {
		return "", err
	}
	return out.String(), nil
}

func matches(cps []rune, at, end int, word string) bool {
	w := []rune(word)
	if at+len(w) > end {
		return false
	}
	for i, r := range w {
		if cps[at+i] != r {
			return false
		}
	}
	return true
}

// appendText は cps[from, to) を全銀カナにして足す。略語の後ろなら先頭の空白、略語の前なら末尾の空白を落とす。
func appendText(out *strings.Builder, cps []rune, from, to int, afterAbbrev, beforeAbbrev, ext bool) error {
	if afterAbbrev {
		for from < to && isSpace(cps[from]) {
			from++
		}
	}
	if beforeAbbrev {
		for to > from && isSpace(cps[to-1]) {
			to--
		}
	}
	r, err := convert(string(cps[from:to]), ext, from)
	if err != nil {
		return err
	}
	out.WriteString(r)
	return nil
}
