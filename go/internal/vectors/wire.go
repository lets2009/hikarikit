package vectors

// 拡充の新しいモジュール（docs/porting-guide-4.md）の正解表を、関数ごとに全件照合する補助。
// 見出しは fn・a〜h（引数の数だけ。少なくとも a〜e）・expected。値は実行役の書き方のまま
// （文字列の \t \n \r \\、表の \; \| など）。Python 版 python/tests/vectors.py の wire_arg・wire_value・check_wire と同じ決まり。

import (
	"encoding/hex"
	"errors"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"testing"
	"time"
)

// Args は読み込んだ引数（型は int64・string・bool・time.Time・[]byte・[][]string・[]any）。
type Args []any

// I は int・long・enum の引数を int にする。
func (a Args) I(n int) int { return int(a[n].(int64)) }

// L は int・long・enum の引数。
func (a Args) L(n int) int64 { return a[n].(int64) }

// S は string の引数。
func (a Args) S(n int) string { return a[n].(string) }

// B は bool の引数。
func (a Args) B(n int) bool { return a[n].(bool) }

// D は date の引数。
func (a Args) D(n int) time.Time { return a[n].(time.Time) }

// Y は bytes の引数。
func (a Args) Y(n int) []byte { return a[n].([]byte) }

// T は table の引数。
func (a Args) T(n int) [][]string { return a[n].([][]string) }

// LL は list:long（list:int）の引数。
func (a Args) LL(n int) []int64 {
	out := []int64{}
	for _, x := range a[n].([]any) {
		out = append(out, x.(int64))
	}
	return out
}

// SL は list:string の引数。
func (a Args) SL(n int) []string {
	out := []string{}
	for _, x := range a[n].([]any) {
		out = append(out, x.(string))
	}
	return out
}

// DL は list:date の引数。
func (a Args) DL(n int) []time.Time {
	out := []time.Time{}
	for _, x := range a[n].([]any) {
		out = append(out, x.(time.Time))
	}
	return out
}

// WFn は 1 つの関数（実行役の関数の表と同じ形）。Types は引数の型（空白区切り。末尾 ? は省略可）、Ret は戻り値の型。
type WFn struct {
	Types string
	Ret   string
	Call  func(a Args) (any, error)
}

type argProtocol struct{ msg string }

func (e *argProtocol) Error() string { return e.msg }

type argInvalid struct{ msg string }

func (e *argInvalid) Error() string { return e.msg }

func wireUnescape(s string) string {
	if !strings.Contains(s, "\\") {
		return s
	}
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		c := s[i]
		if c == '\\' && i+1 < len(s) && strings.IndexByte("tnr\\", s[i+1]) >= 0 {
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

func wireEscape(s string) string {
	s = strings.ReplaceAll(s, "\\", "\\\\")
	s = strings.ReplaceAll(s, "\t", "\\t")
	s = strings.ReplaceAll(s, "\n", "\\n")
	return strings.ReplaceAll(s, "\r", "\\r")
}

func wireSplit(s string, sep byte) []string {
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

func wireCell(s string) string {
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

func wireCellEscape(s string) string {
	s = strings.ReplaceAll(s, "\\", "\\\\")
	s = strings.ReplaceAll(s, ";", "\\;")
	s = strings.ReplaceAll(s, "|", "\\|")
	return strings.NewReplacer("\t", "\\t", "\n", "\\n", "\r", "\\r").Replace(s)
}

func isDigitsOnly(s string) bool {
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

// WireArg は実行役と同じ読み方で、型 t の引数の文字列を値にする。形の誤りは !PROTOCOL、存在しない日付は !INVALID。
func WireArg(t, s string) (any, error) {
	if strings.HasSuffix(t, "?") {
		if s == "!NULL" {
			return nil, nil
		}
		t = strings.TrimSuffix(t, "?")
	}
	if strings.HasPrefix(t, "list:") {
		out := []any{}
		if s == "" {
			return out, nil
		}
		for _, x := range wireSplit(s, '|') {
			v, err := WireArg(t[5:], wireCell(x))
			if err != nil {
				return nil, err
			}
			out = append(out, v)
		}
		return out, nil
	}
	switch t {
	case "int", "long", "enum":
		if !(isDigitsOnly(s) || (len(s) > 1 && s[0] == '-' && isDigitsOnly(s[1:]))) {
			return nil, &argProtocol{"整数ではありません: " + s}
		}
		n, err := strconv.ParseInt(s, 10, 64)
		if err != nil {
			return nil, &argProtocol{"整数の範囲を超えています: " + s}
		}
		if t != "long" && (n < math.MinInt32 || n > math.MaxInt32) {
			return nil, &argProtocol{"整数の範囲を超えています: " + s}
		}
		return n, nil
	case "string":
		return wireUnescape(s), nil
	case "bool":
		if s != "true" && s != "false" {
			return nil, &argProtocol{"true / false ではありません: " + s}
		}
		return s == "true", nil
	case "date":
		ok := len(s) == 10 && s[4] == '-' && s[7] == '-' && isDigitsOnly(s[0:4]) && isDigitsOnly(s[5:7]) && isDigitsOnly(s[8:10])
		if !ok {
			return nil, &argProtocol{"日付ではありません: " + s}
		}
		d, err := time.Parse("2006-01-02", s)
		if err != nil || d.Year() < 1 {
			return nil, &argInvalid{"存在しない日付です: " + s}
		}
		return d, nil
	case "bytes":
		okHex := len(s)%2 == 0
		for i := 0; i < len(s) && okHex; i++ {
			c := s[i]
			okHex = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
		}
		if !okHex {
			return nil, &argProtocol{"16 進（小文字・偶数桁）ではありません"}
		}
		b, _ := hex.DecodeString(s)
		return b, nil
	case "table":
		rows := [][]string{}
		if s == "" {
			return rows, nil
		}
		for _, r := range wireSplit(s, ';') {
			var row []string
			for _, c := range wireSplit(r, '|') {
				row = append(row, wireCell(c))
			}
			rows = append(rows, row)
		}
		return rows, nil
	}
	panic("知らない型: " + t)
}

// WireValue は戻り値を実行役の書き方にする。nil は !NULL。
func WireValue(t string, v any) string {
	if v == nil {
		return "!NULL"
	}
	if strings.HasPrefix(t, "list:") {
		et := t[5:]
		var parts []string
		switch xs := v.(type) {
		case []int:
			for _, x := range xs {
				parts = append(parts, WireValue(et, x))
			}
		case []int64:
			for _, x := range xs {
				parts = append(parts, WireValue(et, x))
			}
		case []string:
			for _, x := range xs {
				parts = append(parts, WireValue(et, x))
			}
		case []time.Time:
			for _, x := range xs {
				parts = append(parts, WireValue(et, x))
			}
		case []bool:
			for _, x := range xs {
				parts = append(parts, WireValue(et, x))
			}
		default:
			panic(fmt.Sprintf("WireValue: list の型が違います %T", v))
		}
		return strings.Join(parts, "|")
	}
	switch t {
	case "int", "long", "enum":
		switch n := v.(type) {
		case int:
			return strconv.Itoa(n)
		case int64:
			return strconv.FormatInt(n, 10)
		}
	case "string":
		return wireEscape(v.(string))
	case "bool":
		return strconv.FormatBool(v.(bool))
	case "date":
		return v.(time.Time).Format("2006-01-02")
	case "bytes":
		return hex.EncodeToString(v.([]byte))
	case "table":
		rows := v.([][]string)
		out := make([]string, len(rows))
		for i, r := range rows {
			cells := make([]string, len(r))
			for j, c := range r {
				cells[j] = wireCellEscape(c)
			}
			out[i] = strings.Join(cells, "|")
		}
		return strings.Join(out, ";")
	}
	panic(fmt.Sprintf("WireValue: 型が合いません %s %T", t, v))
}

// WireClassify は err を !RANGE・!INVALID@場所 などの書き方にする。extra があればそれを先に試す。
func WireClassify(err error, extra func(error) (string, bool)) string {
	var ap *argProtocol
	if errors.As(err, &ap) {
		return "!PROTOCOL"
	}
	var ai *argInvalid
	if errors.As(err, &ai) {
		return "!INVALID"
	}
	if extra != nil {
		if c, ok := extra(err); ok {
			return c
		}
	}
	// bizcore のエラーは Code() で実行役の書き方を返す（bizcore を import しない: 組み立てで bizcore を含まなくてもビルドできるように）
	var ce interface{ Code() string }
	if errors.As(err, &ce) {
		if c := ce.Code(); strings.HasPrefix(c, "!") {
			return c
		}
	}
	// 日付モジュールのエラー（*dates.Error・*datescalendar.CalendarError）は KindName() で種類を返す（dates を import しない: import の循環と、組み立てで依存が増えるのを避ける）
	var ke interface{ KindName() string }
	if errors.As(err, &ke) && ke.KindName() != "" {
		return "!" + ke.KindName()
	}
	return "!INTERNAL:" + err.Error()
}

// WireOutcome は引数の文字列 args を型 fn.Types で読み、fn.Call を呼んで、実行役の書き方の答え（エラーは !RANGE など）を返す。
func WireOutcome(fn WFn, args []string, extra func(error) (string, bool)) (out string) {
	defer func() {
		if r := recover(); r != nil {
			if e, ok := r.(error); ok {
				out = WireClassify(e, extra)
				return
			}
			panic(r)
		}
	}()
	ts := strings.Fields(fn.Types)
	vals := make(Args, len(ts))
	for i, t := range ts {
		a := ""
		if i < len(args) {
			a = args[i]
		}
		v, err := WireArg(t, a)
		if err != nil {
			return WireClassify(err, extra)
		}
		vals[i] = v
	}
	for i, t := range ts {
		if strings.TrimSuffix(t, "?") == "long" && vals[i] != nil && vals[i].(int64) == math.MinInt64 {
			return "!INVALID" // docs/boundary-rules.md §3.1（実行役と同じ）
		}
	}
	v, err := fn.Call(vals)
	if err != nil {
		return WireClassify(err, extra)
	}
	return WireValue(fn.Ret, v)
}

type wireRow struct {
	fn       string
	args     []string
	expected string
}

func readWireRows(t testing.TB, name string) []wireRow {
	t.Helper()
	b, err := os.ReadFile(filepath.Join(Dir(t), name))
	if err != nil {
		t.Fatal(err)
	}
	var header []string
	var rows []wireRow
	for _, line := range strings.Split(string(b), "\n") {
		line = strings.TrimSuffix(line, "\r")
		if strings.HasPrefix(line, "#") || (line == "" && header != nil) {
			continue
		}
		cols := strings.Split(line, "\t")
		if header == nil {
			header = cols
			continue
		}
		d := map[string]string{}
		for i, h := range header {
			if i < len(cols) {
				d[h] = cols[i]
			} else {
				d[h] = ""
			}
		}
		var args []string
		for _, c := range []string{"a", "b", "c", "d", "e", "f", "g", "h"} {
			if v, ok := d[c]; ok {
				args = append(args, v)
			}
		}
		rows = append(rows, wireRow{d["fn"], args, d["expected"]})
	}
	return rows
}

// CheckWire は fns（関数 id → 呼び出し）を、正解表 tables の行で全件照合する。どの関数にも minimum 行以上あること、
// 正解表に fns に無い関数の行が無いこと、不一致が無いことを確かめ、照合した行の数を返す。extra は追加のエラーの書き方（nil 可）。
func CheckWire(t *testing.T, tables []string, fns map[string]WFn, minimum int, extra func(error) (string, bool)) int {
	t.Helper()
	by := map[string][]wireRow{}
	for _, name := range tables {
		for _, r := range readWireRows(t, name) {
			by[r.fn] = append(by[r.fn], r)
		}
	}
	var extraFns []string
	for id := range by {
		if _, ok := fns[id]; !ok {
			extraFns = append(extraFns, id)
		}
	}
	sort.Strings(extraFns)
	if len(extraFns) > 0 {
		t.Errorf("正解表にあるのに照合していない関数: %v", extraFns)
	}
	ids := make([]string, 0, len(fns))
	for id := range fns {
		ids = append(ids, id)
	}
	sort.Strings(ids)
	count := 0
	for _, id := range ids {
		rs := by[id]
		if len(rs) < minimum {
			t.Errorf("正解表に行がありません: %s", id)
			continue
		}
		var ng []string
		for _, r := range rs {
			got := WireOutcome(fns[id], r.args, extra)
			if got != r.expected {
				ng = append(ng, fmt.Sprintf("%s %q\n  期待=[%s]\n  結果=[%s]", id, r.args, r.expected, got))
			}
		}
		if len(ng) > 0 {
			n := len(ng)
			if len(ng) > 10 {
				ng = ng[:10]
			}
			t.Errorf("%s: %d 件の不一致（%d 件中）\n%s", id, n, len(rs), strings.Join(ng, "\n"))
		}
		count += len(rs)
	}
	return count
}
