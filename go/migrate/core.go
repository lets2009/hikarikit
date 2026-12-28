package migrate

import (
	"errors"
	"math/big"
	"strings"

	"mileage-techno.com/hikarikit/bizcore"
	"mileage-techno.com/hikarikit/bizcore/bz"
	"mileage-techno.com/hikarikit/dates"
	"mileage-techno.com/hikarikit/text"
)

// 上限（Python 版 migrate/_core.py と同じ）。
const (
	MaxRows     = 2000000    // 表の行数
	MaxCols     = 1000       // 列番号・定義の規則の数
	MaxLen      = 1000000    // 長さ・幅・桁位置の引数
	MaxDigits   = 38         // 小数の桁数の合計
	MaxScaleSum = 9          // 合計の小数点以下の桁数
	MaxList     = 1000000    // 一覧の要素数
	WS          = " \t\r\n　" // 空白として扱う文字（前後を取る・空の判定）
)

// I63 は 64 ビット符号つき整数の最大（合計の答えの範囲）。
var I63 = big.NewInt(9223372036854775807)

// ---------------------------------------------------------------- エラー

// ErrKind は err（bizcore のエラーか日付モジュールのエラー）の種類の名前（RANGE・INVALID・PARSE・PROTOCOL）。それ以外は空。
func ErrKind(err error) string {
	if e, ok := bizcore.AsError(err); ok {
		return e.Kind.String()
	}
	if k := dates.KindOf(err); k != 0 {
		return k.String()
	}
	return ""
}

// IsCatch は err が Python 版の CATCH（このモジュールの例外と日付の部品の例外）に当たるか。
func IsCatch(err error) bool { return ErrKind(err) != "" }

// CodeOf はエラーを実行役の書き方（!INVALID@場所 など）にする。
func CodeOf(err error) string {
	if e, ok := bizcore.AsError(err); ok {
		return e.Code()
	}
	return "!" + ErrKind(err)
}

// At は表の where 番目（行:列）で起きたエラー err を、場所つきのエラーにする。
// !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（場所 @ は !INVALID だけ）。
func At(err error, where string) error {
	code := codeOf(err)
	switch ErrKind(err) {
	case "RANGE":
		return bz.RangeErr("", code)
	case "PARSE":
		// 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
		code = CodeCellUnreadable
	}
	return bz.InvalidW(where, "", code)
}

// codeOf は errors.As で取れるエラー番号（無ければ空文字）。
func codeOf(err error) string {
	var c interface{ ErrorCode() string }
	if errors.As(err, &c) {
		return c.ErrorCode()
	}
	return ""
}

// Try は f を実行し、CATCH に当たる panic を error にして返す（それ以外の panic は投げ直す）。
func Try(f func()) (err error) {
	defer func() {
		if r := recover(); r != nil {
			if e, ok := r.(error); ok && IsCatch(e) {
				err = e
				return
			}
			panic(r)
		}
	}()
	f()
	return nil
}

// Lib は既存のモジュールの関数の結果を受ける。そのモジュールの誤りは !INVALID にする（日付・このモジュールの誤りはそのまま）。
func Lib[T any](v T, err error) T {
	if err == nil {
		return v
	}
	if IsCatch(err) {
		panic(err)
	}
	panic(bz.Invalid("不正な値です", codeOf(err))) // そのモジュールの番号をそのまま引き継ぐ
}

// ---------------------------------------------------------------- 文字・オプション

// Strip は前後の空白（WS）を取る。
func Strip(s string) string { return strings.Trim(s, WS) }

// AsciiLower は英大文字だけを小文字にする。
func AsciiLower(s string) string {
	b := []byte(s)
	for i, c := range b {
		if c >= 'A' && c <= 'Z' {
			b[i] = c + 32
		}
	}
	return string(b)
}

// IsDig は 1 文字以上の ASCII の数字だけか。
func IsDig(s string) bool { return bizcore.IsASCIIDigits(s) }

// FoldKey は照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）。
func FoldKey(s string, flags int) string {
	if flags&2 != 0 {
		s = bizcore.FullwidthASCIIToHalf(s)
	}
	if flags&1 != 0 {
		s = Strip(s)
	}
	if flags&4 != 0 {
		s = AsciiLower(s)
	}
	return s
}

// ParseOpts は 名前=値;…（bizcore の spec と同じ決まり）。
func ParseOpts(spec string, allowed []string, required ...string) bizcore.Spec {
	return bz.ParseSpec(spec, allowed, required)
}

// OptInt は spec の整数（-?[0-9]+・18 桁まで）。無ければ def。形・範囲の誤りは !INVALID@名前。
func OptInt(o bizcore.Spec, name string, lo, hi, def int64) int {
	return int(bz.SpecInt(o, name, lo, hi, def))
}

// OptCols は 1,3,5 の列番号の並び（1〜1000・重なりなし）。無ければ nil（ok=false）。誤りは !INVALID@名前。
func OptCols(o bizcore.Spec, name string, maxn int) ([]int, bool) {
	v, ok := o[name]
	if !ok {
		return nil, false
	}
	return ParseCols(v, name, maxn), true
}

// ParseCols は列番号の並び。
func ParseCols(v, where string, maxn int) []int {
	parts := strings.Split(v, ",")
	if len(parts) > maxn {
		panic(bz.InvalidW(where, "", CodeBadColumnList))
	}
	var out []int
	for _, p := range parts {
		if !IsDig(p) || len(p) > 4 || p[0] == '0' {
			panic(bz.InvalidW(where, "", CodeBadColumnList))
		}
		n := atoi(p)
		if n < 1 || n > MaxCols {
			panic(bz.InvalidW(where, "", CodeBadColumnList))
		}
		for _, x := range out {
			if x == n {
				panic(bz.InvalidW(where, "", CodeBadColumnList))
			}
		}
		out = append(out, n)
	}
	return out
}

func atoi(s string) int {
	n := 0
	for i := 0; i < len(s); i++ {
		n = n*10 + int(s[i]-'0')
	}
	return n
}

// Atoi は ASCII の数字だけの文字列を整数にする（長さは呼ぶ側が先に制限する）。
func Atoi(s string) int { return atoi(s) }

// CheckTable は表の行数の上限。
func CheckTable(t [][]string) {
	if len(t) > MaxRows {
		panic(bz.RangeErr("範囲の外です", CodeTooManyRows))
	}
}

// Cell は 1 始まりの列番号のセル。行が短ければ空。
func Cell(row []string, c int) string {
	if c <= len(row) {
		return row[c-1]
	}
	return ""
}

// Width は表の最大の幅。
func Width(t [][]string) int {
	w := 0
	for _, r := range t {
		if len(r) > w {
			w = len(r)
		}
	}
	return w
}

// NeedCol は列番号の確かめ（1 未満は !INVALID・1000 超は !RANGE）。
func NeedCol(c int) int {
	if c < 1 {
		panic(bz.Invalid("不正な値です", CodeBadColumnNumber))
	}
	if c > MaxCols {
		panic(bz.RangeErr("範囲の外です", CodeColumnTooLarge))
	}
	return c
}

// Row は行番号つきの行。
type Row struct {
	N   int // 1 始まりの行番号
	Row []string
}

// DataRows は見出し（header なら 1 行目）を除いた行（行番号つき）。
func DataRows(table [][]string, header bool) []Row {
	CheckTable(table)
	out := make([]Row, 0, len(table))
	for i, r := range table {
		if header && i == 0 {
			continue
		}
		out = append(out, Row{i + 1, r})
	}
	return out
}

// ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）

// Dec は (符号つき整数, 小数点以下の桁数)。
type Dec struct {
	V *big.Int
	S int
}

func bigPow10(k int) *big.Int { return bizcore.BigPow10(k) }

// ReadNumber は数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。
//
// 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: 1234 1,234（3 桁区切りだけ）12.50 +5 -5 −5 △5 ▲5 (1,234) ¥1,234 1,234円 5-（末尾のマイナス）-¥5。
// 負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・
// 2 小数点以下の末尾の 0 を落とす。
func ReadNumber(text string, mode int) Dec {
	s := bizcore.FullwidthASCIIToHalf(text)
	s = strings.NewReplacer("－", "-", "−", "-", "￥", "¥", "，", ",").Replace(s)
	s = Strip(s)
	neg := 0
	if strings.HasPrefix(s, "(") && strings.HasSuffix(s, ")") && len(s) >= 2 {
		neg++
		s = Strip(s[1 : len(s)-1])
	}
	if strings.HasPrefix(s, "△") || strings.HasPrefix(s, "▲") {
		neg++
		s = Strip(s[len("△"):])
	}
	if strings.HasPrefix(s, "+") || strings.HasPrefix(s, "-") {
		if s[0] == '-' {
			neg++
		}
		s = Strip(s[1:])
	}
	if strings.HasPrefix(s, "¥") {
		s = Strip(s[len("¥"):])
		if strings.HasPrefix(s, "+") || strings.HasPrefix(s, "-") {
			if s[0] == '-' {
				neg++
			}
			s = Strip(s[1:])
		}
	}
	if strings.HasSuffix(s, "円") {
		s = Strip(s[:len(s)-len("円")])
	}
	if strings.HasSuffix(s, "-") {
		neg++
		s = Strip(s[:len(s)-1])
	}
	if neg > 1 || s == "" {
		panic(bz.ParseErr("読み取れません", CodeNumberUnreadable))
	}
	ip, fp := s, ""
	if i := strings.Index(s, "."); i >= 0 {
		ip, fp = s[:i], s[i+1:]
		if !IsDig(fp) {
			panic(bz.ParseErr("読み取れません", CodeNumberUnreadable))
		}
	}
	if strings.Contains(ip, ",") {
		g := strings.Split(ip, ",")
		ok := len(g[0]) >= 1 && len(g[0]) <= 3
		for _, x := range g[1:] {
			if len(x) != 3 {
				ok = false
			}
		}
		for _, x := range g {
			if !IsDig(x) {
				ok = false
			}
		}
		if !ok {
			panic(bz.ParseErr("読み取れません", CodeNumberUnreadable))
		}
		ip = strings.Join(g, "")
	}
	if !IsDig(ip) {
		panic(bz.ParseErr("読み取れません", CodeNumberUnreadable))
	}
	ip = strings.TrimLeft(ip, "0")
	if ip == "" {
		ip = "0"
	}
	switch mode {
	case 2:
		fp = strings.TrimRight(fp, "0")
	case 1:
		if strings.Trim(fp, "0") != "" {
			panic(bz.Invalid("不正な値です", CodeNotWholeNumber))
		}
		fp = ""
	}
	nd := len(ip)
	if ip == "0" {
		nd = 0 // 整数部が 0 だけなら 0 桁と数える
	}
	if nd+len(fp) > MaxDigits {
		panic(bz.RangeErr("範囲の外です", CodeNumberTooLong))
	}
	v, _ := new(big.Int).SetString(ip+fp, 10)
	if neg > 0 && v.Sign() != 0 {
		v.Neg(v)
	}
	return Dec{v, len(fp)}
}

// FmtDec は (整数, 桁数) → 小数の文字列（桁数どおり）。
func FmtDec(v *big.Int, scale int) string {
	a := new(big.Int).Abs(v).String()
	if len(a) < scale+1 {
		a = strings.Repeat("0", scale+1-len(a)) + a
	}
	body := a
	if scale > 0 {
		body = a[:len(a)-scale] + "." + a[len(a)-scale:]
	}
	if v.Sign() < 0 {
		return "-" + body
	}
	return body
}

// Rescale は桁数 s の整数 v を桁数 n にそろえる（桁を減らすときは端数処理）。
func Rescale(v *big.Int, s, n, mode int) *big.Int {
	if n >= s {
		return new(big.Int).Mul(v, bigPow10(n-s))
	}
	return bz.BigRoundDiv(v, bigPow10(s-n), mode)
}

// NDigits は絶対値の桁数。
func NDigits(v *big.Int) int { return len(new(big.Int).Abs(v).String()) }

// DecCmp は 2 つの小数の比べ（-1・0・1）。
func DecCmp(a, b Dec) int {
	s := a.S
	if b.S > s {
		s = b.S
	}
	x := new(big.Int).Mul(a.V, bigPow10(s-a.S))
	y := new(big.Int).Mul(b.V, bigPow10(s-b.S))
	return x.Cmp(y)
}

// SumScaled は (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
// check なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE。
func SumScaled(vals []Dec, check bool) (*big.Int, int) {
	sc := 0
	for _, d := range vals {
		if d.S > sc {
			sc = d.S
		}
	}
	if sc > MaxScaleSum {
		panic(bz.RangeErr("範囲の外です", CodeScaleTooLarge))
	}
	total := new(big.Int)
	for _, d := range vals {
		total.Add(total, new(big.Int).Mul(d.V, bigPow10(sc-d.S)))
	}
	if check && new(big.Int).Abs(total).Cmp(I63) > 0 {
		panic(bz.RangeErr("範囲の外です", CodeSumOutOfRange))
	}
	return total, sc
}

// ---------------------------------------------------------------- 空・真偽のゆれ

var (
	blankTokens = []string{"", "null", "nil", "n/a", "-", "--", "\\n"}
	trueTokens  = []string{"1", "y", "yes", "true", "t", "on", "有", "有り", "あり", "○", "〇", "◯", "◎", "はい", "要", "真"}
	falseTokens = []string{"0", "n", "no", "false", "f", "off", "無", "無し", "なし", "×", "✕", "いいえ", "不要", "偽"}
)

func inList(xs []string, s string) bool {
	for _, x := range xs {
		if x == s {
			return true
		}
	}
	return false
}

func tok(s string) string { return AsciiLower(Strip(bizcore.FullwidthASCIIToHalf(s))) }

// IsBlank は空のゆれ（空・NULL・-・n/a など）か。
func IsBlank(text string) bool { return inList(blankTokens, tok(text)) }

// ParseBool は真偽のゆれ（1・Y・有・○ など）を真偽にする。空のゆれは nil。
func ParseBool(text string) *bool {
	t := tok(text)
	if inList(blankTokens, t) {
		return nil
	}
	var b bool
	switch {
	case inList(trueTokens, t):
		b = true
	case inList(falseTokens, t):
		b = false
	default:
		panic(bz.Invalid("不正な値です", CodeBadBool))
	}
	return &b
}

// ---------------------------------------------------------------- 長さ・文字

// CharLen は 1 文字の長さ。unit 0 文字数・1 CP932 のバイト数・2 UTF-8 のバイト数。CP932 で表せない文字は !INVALID。
func CharLen(c rune, unit int) int {
	if unit == 0 {
		return 1
	}
	if unit == 2 {
		switch {
		case c < 0x80:
			return 1
		case c < 0x800:
			return 2
		case c < 0x10000:
			return 3
		}
		return 4
	}
	if !text.IsCp932Char(c) {
		panic(bz.Invalid("不正な値です", CodeCharNotCp932))
	}
	if c <= 0x7F || (c >= 0xFF61 && c <= 0xFF9F) {
		return 1
	}
	return 2
}

// TextLength は文字列の長さ。
func TextLength(s string, unit int) int {
	n := 0
	for _, c := range s {
		n += CharLen(c, unit)
	}
	return n
}

// 手本（Python）は単独のサロゲートを含む文字列を !INVALID にするが、Go の文字列は UTF-8 で単独のサロゲートが現れないので、その検査は無い。

// RuneLen は文字（コードポイント）の数。
func RuneLen(s string) int { return len([]rune(s)) }
