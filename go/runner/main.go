// JP Hikari Kit Go 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
//
// 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
// 「ERR<TAB>!エラー<TAB>メッセージ」を返す。標準ライブラリだけ・Go 1.21 以上。
//
// モジュールごとのファイル（mod_dates.go など）はビルドタグ hikarikitrunner が付いていて、
// build.sh が「go/ にあるパッケージに対応するファイルだけ」を集めてビルドする。
// 選ばれていないモジュールの関数は表に入らず、!PROTOCOL で断る。
//
// ビルド: sh runner/build.sh（go/ の中から）。起動: runner/bin/hikarikit-runner
package main

import (
	"bufio"
	"encoding/hex"
	"errors"
	"fmt"
	"math"
	"os"
	"sort"
	"strconv"
	"strings"
	"time"
)

const (
	version = "1.0.0"
	null    = "!NULL"
)

// protocolError は引数の数・型の誤り（!PROTOCOL）。
type protocolError struct{ msg string }

func (e *protocolError) Error() string { return e.msg }

func protocol(msg string) error { return &protocolError{msg} }

// runnerError は実行役が自分で返すエラー（code は !INVALID など）。
type runnerError struct{ code, msg string }

func (e *runnerError) Error() string { return e.msg }

func invalid(msg string) error { return &runnerError{"!INVALID", msg} }

// invalidCode は番号つきの !INVALID（文の先頭に「[HK-COM-0002] 」を付ける。共通の部品なので番号は文字列で書く）。
func invalidCode(code, msg string) error { return invalid("[" + code + "] " + msg) }

// ---------------------------------------------------------------------------
// 値の読み書き（docs/runner-protocol.md「値の書き方」）
// ---------------------------------------------------------------------------

func unescape(s string) string {
	if !strings.Contains(s, "\\") {
		return s
	}
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c == '\\' && i+1 < len(s) && (s[i+1] == 't' || s[i+1] == 'n' || s[i+1] == 'r' || s[i+1] == '\\') {
			switch s[i+1] {
			case 't':
				b.WriteByte('\t')
			case 'n':
				b.WriteByte('\n')
			case 'r':
				b.WriteByte('\r')
			default:
				b.WriteByte('\\')
			}
			i++
		} else {
			b.WriteByte(c)
		}
	}
	return b.String()
}

func escape(s string) string {
	s = strings.ReplaceAll(s, "\\", "\\\\")
	s = strings.ReplaceAll(s, "\t", "\\t")
	s = strings.ReplaceAll(s, "\n", "\\n")
	return strings.ReplaceAll(s, "\r", "\\r")
}

// splitUnescaped は表・リスト用の区切り。「\」で始まる 2 文字（\; \| \\）は 1 つとして扱い、要素の「\」はまだ外さない。
func splitUnescaped(s string, sep byte) []string {
	var parts []string
	var cur []byte
	for i := 0; i < len(s); i++ {
		c := s[i]
		switch {
		case c == '\\' && i+1 < len(s):
			cur = append(cur, s[i], s[i+1])
			i++
		case c == sep:
			parts = append(parts, string(cur))
			cur = nil
		default:
			cur = append(cur, c)
		}
	}
	return append(parts, string(cur))
}

func cellUnescape(s string) string {
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c == '\\' && i+1 < len(s) && strings.IndexByte(";|\\tnr", s[i+1]) >= 0 {
			switch s[i+1] {
			case 't':
				b.WriteByte('\t')
			case 'n':
				b.WriteByte('\n')
			case 'r':
				b.WriteByte('\r')
			default:
				b.WriteByte(s[i+1])
			}
			i++
		} else {
			b.WriteByte(c)
		}
	}
	return b.String()
}

func cellEscape(s string) string {
	s = strings.ReplaceAll(s, "\\", "\\\\")
	s = strings.ReplaceAll(s, ";", "\\;")
	s = strings.ReplaceAll(s, "|", "\\|")
	s = strings.ReplaceAll(s, "\t", "\\t")
	s = strings.ReplaceAll(s, "\n", "\\n")
	return strings.ReplaceAll(s, "\r", "\\r")
}

func parseTable(s string) [][]string {
	if s == "" {
		return nil
	}
	var rows [][]string
	for _, r := range splitUnescaped(s, ';') {
		var row []string
		for _, c := range splitUnescaped(r, '|') {
			row = append(row, cellUnescape(c))
		}
		rows = append(rows, row)
	}
	return rows
}

func formatTable(rows [][]string) string {
	out := make([]string, len(rows))
	for i, r := range rows {
		cells := make([]string, len(r))
		for j, c := range r {
			cells[j] = cellEscape(c)
		}
		out[i] = strings.Join(cells, "|")
	}
	return strings.Join(out, ";")
}

func isDigits(s string) bool {
	if s == "" {
		return false
	}
	for i := 0; i < len(s); i++ {
		if s[i] < '0' || s[i] > '9' {
			return false
		}
	}
	return true
}

func isLowerHex(s string) bool {
	if len(s)%2 != 0 {
		return false
	}
	for i := 0; i < len(s); i++ {
		c := s[i]
		if !(c >= '0' && c <= '9') && !(c >= 'a' && c <= 'f') {
			return false
		}
	}
	return true
}

func parseDate(s string) (time.Time, error) {
	ok := len(s) == 10 && s[4] == '-' && s[7] == '-' &&
		isDigits(s[0:4]) && isDigits(s[5:7]) && isDigits(s[8:10])
	if !ok {
		return time.Time{}, protocol("日付（YYYY-MM-DD）ではありません: " + s)
	}
	// 形（YYYY-MM-DD）は合うが存在しない日（2100-02-29・0000-01-01）は、取り決めどおり !INVALID（!PROTOCOL ではない）
	d, err := time.Parse("2006-01-02", s)
	if err != nil || d.Year() < 1 {
		return time.Time{}, invalidCode("HK-COM-0002", "存在しない日付です: "+s)
	}
	return d, nil
}

// parseValue は型 t（int long string bool date enum bytes table list:型）の文字列を値にする。
// 整数は int64、列挙は int64、日付は time.Time、bytes は []byte、table は [][]string、list は []any。
func parseValue(t, s string) (any, error) {
	if strings.HasPrefix(t, "list:") {
		if s == "" {
			return []any{}, nil
		}
		var out []any
		for _, x := range splitUnescaped(s, '|') {
			v, err := parseValue(t[5:], cellUnescape(x))
			if err != nil {
				return nil, err
			}
			out = append(out, v)
		}
		return out, nil
	}
	switch t {
	case "int", "long", "enum":
		if !(isDigits(s) || (len(s) > 1 && s[0] == '-' && isDigits(s[1:]))) {
			return nil, protocol("整数ではありません: " + s)
		}
		n, err := strconv.ParseInt(s, 10, 64)
		if err != nil {
			return nil, protocol("整数が大きすぎます: " + s)
		}
		// int・enum は 32 ビット、long は 64 ビットの整数に入る値だけを受ける（外は !PROTOCOL。docs/boundary-rules.md の 2.3）
		if t != "long" && (n < math.MinInt32 || n > math.MaxInt32) {
			return nil, protocol("整数の範囲を超えています: " + s)
		}
		return n, nil
	case "string":
		return unescape(s), nil
	case "bool":
		if s != "true" && s != "false" {
			return nil, protocol("true / false ではありません: " + s)
		}
		return s == "true", nil
	case "date":
		return parseDate(s)
	case "bytes":
		// 16 進の小文字・偶数桁だけ（大文字・空白は !PROTOCOL。docs/runner-protocol.md）
		if !isLowerHex(s) {
			return nil, protocol("16 進（小文字・偶数桁）ではありません")
		}
		b, err := hex.DecodeString(s)
		if err != nil {
			return nil, protocol("16 進ではありません")
		}
		return b, nil
	case "table":
		return parseTable(s), nil
	}
	return nil, protocol("知らない型: " + t)
}

// formatValue は戻り値を書き方の文字列にする。nil は !NULL。
func formatValue(t string, v any) (string, error) {
	if v == nil {
		return null, nil
	}
	switch t {
	case "int", "long", "enum":
		switch n := v.(type) {
		case int:
			return strconv.Itoa(n), nil
		case int64:
			return strconv.FormatInt(n, 10), nil
		}
	case "string":
		if s, ok := v.(string); ok {
			return escape(s), nil
		}
	case "bool":
		if b, ok := v.(bool); ok {
			return strconv.FormatBool(b), nil
		}
	case "date":
		if d, ok := v.(time.Time); ok {
			return d.Format("2006-01-02"), nil
		}
	case "bytes":
		if b, ok := v.([]byte); ok {
			return hex.EncodeToString(b), nil
		}
	case "table":
		if r, ok := v.([][]string); ok {
			return formatTable(r), nil
		}
	}
	if strings.HasPrefix(t, "list:") {
		return formatList(t[5:], v)
	}
	return "", fmt.Errorf("戻り値の型が合いません: %s", t)
}

// formatList は一覧（[]int・[]string・[]time.Time）を要素の型 et で書いて | でつなぐ。空の一覧は空文字。
func formatList(et string, v any) (string, error) {
	var parts []string
	switch xs := v.(type) {
	case []int:
		for _, x := range xs {
			p, err := formatValue(et, x)
			if err != nil {
				return "", err
			}
			parts = append(parts, p)
		}
	case []int64:
		for _, x := range xs {
			p, err := formatValue(et, x)
			if err != nil {
				return "", err
			}
			parts = append(parts, p)
		}
	case []string:
		for _, x := range xs {
			p, err := formatValue(et, x)
			if err != nil {
				return "", err
			}
			parts = append(parts, p)
		}
	case []time.Time:
		for _, x := range xs {
			p, err := formatValue(et, x)
			if err != nil {
				return "", err
			}
			parts = append(parts, p)
		}
	default:
		return "", fmt.Errorf("戻り値の型が合いません: list:%s", et)
	}
	return strings.Join(parts, "|"), nil
}

// ---------------------------------------------------------------------------
// 関数の表
// ---------------------------------------------------------------------------

// args は読み込んだ引数。省略された引数は nil。
type args []any

func (a args) i(n int) int        { return int(a[n].(int64)) }
func (a args) l(n int) int64      { return a[n].(int64) }
func (a args) s(n int) string     { return a[n].(string) }
func (a args) b(n int) bool       { return a[n].(bool) }
func (a args) d(n int) time.Time  { return a[n].(time.Time) }
func (a args) y(n int) []byte     { return a[n].([]byte) }
func (a args) t(n int) [][]string { return a[n].([][]string) }

// ll は list:long（または list:int）の引数。
func (a args) ll(n int) []int64 {
	out := []int64{}
	for _, x := range a[n].([]any) {
		out = append(out, x.(int64))
	}
	return out
}

// sl は list:string の引数。
func (a args) sl(n int) []string {
	out := []string{}
	for _, x := range a[n].([]any) {
		out = append(out, x.(string))
	}
	return out
}

// dl は date のリスト。
func (a args) dl(n int) []time.Time {
	var out []time.Time
	for _, x := range a[n].([]any) {
		out = append(out, x.(time.Time))
	}
	return out
}

// fn は 1 つの関数。types は引数の型（末尾 ? は省略可）、ret は戻り値の型。
type fn struct {
	types []string
	ret   string
	call  func(a args) (any, error)
}

var (
	funcs       = map[string]*fn{}
	expansion   = map[string]bool{} // 拡充の新しいモジュールの関数（long の引数の −2^63 を !INVALID にする。docs/boundary-rules.md §3.1）
	classifiers []func(err error) (string, bool)
)

// add は関数を表に入れる。types は空白区切り。
func add(id, types, ret string, call func(a args) (any, error)) {
	funcs[id] = &fn{strings.Fields(types), ret, call}
}

// addX は拡充の新しいモジュール（docs/porting-guide-4.md）の関数を表に入れる。long の引数の −2^63 は !INVALID。
func addX(id, types, ret string, call func(a args) (any, error)) {
	add(id, types, ret, call)
	expansion[id] = true
}

// enumCode は番号が lo〜hi ならそのまま返す。外れたら !INVALID。
func enumCode(code, lo, hi int) (int, error) {
	if code < lo || code > hi {
		return 0, invalidCode("HK-COM-0001", "列挙の番号が不正です: "+strconv.Itoa(code))
	}
	return code, nil
}

// ---------------------------------------------------------------------------
// エラーの表記
// ---------------------------------------------------------------------------

func errorCode(err error) (string, bool) {
	var re *runnerError
	if errors.As(err, &re) {
		return re.code, true
	}
	for _, c := range classifiers {
		if code, ok := c(err); ok {
			return code, true
		}
	}
	return "", false
}

func oneLine(s string) string {
	r := strings.NewReplacer("\t", " ", "\r", " ", "\n", " ")
	return r.Replace(s)
}

// ---------------------------------------------------------------------------
// 1 行の処理
// ---------------------------------------------------------------------------

// handle は 1 行を処理して、返す 1 行（改行なし）を返す。quit が true なら終了。
func handle(line string) (out string, quit bool) {
	switch line {
	case "!quit":
		return "", true
	case "!hello":
		return fmt.Sprintf("OK\thikarikit-runner\tgo\t%s\t%d", version, len(funcs)), false
	case "!list":
		ids := make([]string, 0, len(funcs))
		for id := range funcs {
			ids = append(ids, id)
		}
		sort.Strings(ids)
		return "OK\t" + strings.Join(ids, "|"), false
	}
	fields := strings.Split(line, "\t")
	f, ok := funcs[fields[0]]
	if !ok {
		return "ERR\t!PROTOCOL\t" + oneLine("この実行役にない関数です: "+fields[0]), false
	}
	raw := fields[1:]
	required := 0
	for i, t := range f.types {
		if !strings.HasSuffix(t, "?") {
			required = i + 1
		}
	}
	if len(raw) < required || len(raw) > len(f.types) {
		return "ERR\t!PROTOCOL\t" + fmt.Sprintf("引数の数が違います（%d〜%d 個。受け取ったのは %d 個）",
			required, len(f.types), len(raw)), false
	}
	a := make(args, len(f.types))
	for i, t := range f.types {
		optional := strings.HasSuffix(t, "?")
		t = strings.TrimSuffix(t, "?")
		if i >= len(raw) || raw[i] == null {
			if !optional {
				return "ERR\t!PROTOCOL\t" + fmt.Sprintf("%d 番目の引数は省略できません", i+1), false
			}
			continue
		}
		v, err := parseValue(t, raw[i])
		if err != nil {
			var re *runnerError
			if errors.As(err, &re) {
				return "ERR\t" + oneLine(re.code) + "\t" + oneLine(re.msg), false
			}
			return "ERR\t!PROTOCOL\t" + oneLine(err.Error()), false
		}
		a[i] = v
	}
	if expansion[fields[0]] {
		for i, t := range f.types {
			if strings.TrimSuffix(t, "?") == "long" && a[i] != nil && a[i].(int64) == math.MinInt64 {
				return "ERR\t!INVALID\t[HK-COM-0005] 64 ビットの最小値は受けません", false
			}
		}
	}
	return call(f, a), false
}

// call は関数を呼び、例外（panic）も ERR にして返す。
func call(f *fn, a args) (out string) {
	defer func() {
		if r := recover(); r != nil {
			out = "ERR\t!INTERNAL\t" + oneLine(fmt.Sprint("panic: ", r))
		}
	}()
	v, err := f.call(a)
	if err != nil {
		var pe *protocolError
		if errors.As(err, &pe) {
			return "ERR\t!PROTOCOL\t" + oneLine(pe.msg)
		}
		if code, ok := errorCode(err); ok {
			return "ERR\t" + oneLine(code) + "\t" + oneLine(err.Error())
		}
		return "ERR\t!INTERNAL\t" + oneLine(err.Error())
	}
	s, ferr := formatValue(f.ret, v)
	if ferr != nil {
		return "ERR\t!INTERNAL\t" + oneLine(ferr.Error())
	}
	return "OK\t" + s
}

func main() {
	in := bufio.NewReaderSize(os.Stdin, 1<<20)
	out := bufio.NewWriter(os.Stdout)
	defer out.Flush()
	for {
		line, err := in.ReadString('\n')
		if line != "" || err == nil {
			line = strings.TrimSuffix(line, "\n")
			res, quit := handle(strings.ToValidUTF8(line, "�"))
			if quit {
				return
			}
			out.WriteString(res + "\n")
			out.Flush()
		}
		if err != nil {
			return
		}
	}
}
