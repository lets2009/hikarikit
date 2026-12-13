package vectors

import (
	"fmt"
	"strconv"
	"strings"
	"testing"
	"time"
)

// Fn は日付の拡充・旧暦の正解表の 1 行（引数 a〜e の文字列）から関数を呼ぶ。
// エラーは panic(error) で返してよい（Must・Int が使う）。nil は「値なし」（!NULL）。
type Fn func(a [5]string) any

// Must は err があれば panic(err) する（RunFunctions が受け止める）。
func Must[T any](v T, err error) T {
	if err != nil {
		panic(err)
	}
	return v
}

// Int は整数の引数を読む。
func Int(s string) int {
	n, err := strconv.Atoi(s)
	if err != nil {
		panic(fmt.Sprintf("整数ではありません: %q", s))
	}
	return n
}

func cellEscape(s string) string {
	s = strings.ReplaceAll(s, "\\", "\\\\")
	s = strings.ReplaceAll(s, ";", "\\;")
	s = strings.ReplaceAll(s, "|", "\\|")
	s = strings.ReplaceAll(s, "\t", "\\t")
	return strings.ReplaceAll(s, "\n", "\\n")
}

// Wire は戻り値を、実行役の取り決めと同じ書き方の文字列にする（日付は YYYY-MM-DD・真偽は true/false・
// nil は !NULL・一覧は | でつなぐ・表は行を ; 列を | でつなぐ）。
func Wire(v any) string {
	switch x := v.(type) {
	case nil:
		return "!NULL"
	case bool:
		if x {
			return "true"
		}
		return "false"
	case time.Time:
		return x.Format("2006-01-02")
	case int:
		return strconv.Itoa(x)
	case string:
		return x
	case []int:
		p := make([]string, len(x))
		for i, e := range x {
			p[i] = strconv.Itoa(e)
		}
		return strings.Join(p, "|")
	case []string:
		return strings.Join(x, "|")
	case []time.Time:
		p := make([]string, len(x))
		for i, e := range x {
			p[i] = e.Format("2006-01-02")
		}
		return strings.Join(p, "|")
	case [][]string:
		rows := make([]string, len(x))
		for i, r := range x {
			cells := make([]string, len(r))
			for j, c := range r {
				cells[j] = cellEscape(c)
			}
			rows[i] = strings.Join(cells, "|")
		}
		return strings.Join(rows, ";")
	}
	panic(fmt.Sprintf("Wire: 知らない型 %T", v))
}

// Outcome は f の結果を Wire の書き方で返す。panic した error は classify で !RANGE・!INVALID・!PARSE などにする。
func Outcome(f func() any, classify func(error) string) (out string) {
	defer func() {
		if r := recover(); r != nil {
			if err, ok := r.(error); ok {
				out = classify(err)
				return
			}
			panic(r)
		}
	}()
	return Wire(f())
}

// RunFunctions は fns（関数 id → 呼び出し）を、正解表 tables の行で全件照合する。
// どの関数にも 1 行以上あること、不一致が無いことを確かめ、照合した行数を返す。
func RunFunctions(t *testing.T, tables []string, fns map[string]Fn, classify func(error) string) int {
	t.Helper()
	rows := map[string][][7]string{}
	for _, name := range tables {
		for _, r := range TSV(t, name) {
			if len(r) == 0 || r[0] == "" {
				continue
			}
			var row [7]string
			copy(row[:], r)
			rows[r[0]] = append(rows[r[0]], row)
		}
	}
	count := 0
	for id, call := range fns {
		rs := rows[id]
		if len(rs) == 0 {
			t.Errorf("正解表に行がありません: %s", id)
			continue
		}
		var ng []string
		for _, r := range rs {
			a := [5]string{r[1], r[2], r[3], r[4], r[5]}
			got := Outcome(func() any { return call(a) }, classify)
			if got != r[6] {
				ng = append(ng, fmt.Sprintf("%s %q\n  期待=[%s]\n  結果=[%s]", id, a, r[6], got))
			}
		}
		if len(ng) > 0 {
			if len(ng) > 10 {
				ng = ng[:10]
			}
			t.Errorf("%s: 不一致（%d 件中）\n%s", id, len(rs), strings.Join(ng, "\n"))
		}
		count += len(rs)
	}
	return count
}
