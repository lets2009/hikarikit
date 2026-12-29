package comcodes

import (
	"errors"
	"math/big"
	"reflect"
	"strconv"
	"strings"
	"unicode/utf8"
)

// エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用）。
// 公開の関数の出入口で、エラーが返ったときだけ Look を呼ぶ。エラー番号から見る引数を選び、「（引数 taxable_income: 負の数）」を文の末尾に足す。
// 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。
// 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md、手本は python/hikarikit/com_error_detail.py。

const lookMark = "（引数 "

// shape は値の書き方。show が真なら値、偽なら形だけ。
func shape(v any, show bool) string {
	switch x := v.(type) {
	case nil:
		return "値なし"
	case bool:
		return boolShape(x, show)
	case int:
		return intShape(int64(x), show)
	case int64:
		return intShape(x, show)
	case int32:
		return intShape(int64(x), show)
	case string:
		return strShape(x)
	case *big.Int:
		if x == nil {
			return "値なし"
		}
		return bigShape(x, show)
	case big.Int:
		return bigShape(&x, show)
	case []byte:
		return strconv.Itoa(len(x)) + " バイト"
	}
	rv := reflect.ValueOf(v)
	if rv.Kind() == reflect.Ptr && !rv.IsNil() && rv.Elem().Kind() != reflect.Struct {
		return shape(rv.Elem().Interface(), show) // *int64・*string など（省略できる引数）は中身の形
	}
	switch rv.Kind() {
	case reflect.Bool:
		return boolShape(rv.Bool(), show)
	case reflect.Int, reflect.Int8, reflect.Int16, reflect.Int32, reflect.Int64:
		return intShape(rv.Int(), show)
	case reflect.Uint, reflect.Uint8, reflect.Uint16, reflect.Uint32, reflect.Uint64, reflect.Uintptr:
		return bigShape(new(big.Int).SetUint64(rv.Uint()), show)
	case reflect.String:
		return strShape(rv.String())
	case reflect.Ptr, reflect.Interface, reflect.Map, reflect.Slice, reflect.Func, reflect.Chan:
		if rv.IsNil() && rv.Kind() != reflect.Slice && rv.Kind() != reflect.Map {
			return "値なし"
		}
	}
	if d, ok := v.(interface{ Year() int }); ok && d != nil {
		return "日付"
	}
	if rv.Kind() == reflect.Slice && rv.Type().Elem().Kind() == reflect.Uint8 {
		return strconv.Itoa(rv.Len()) + " バイト"
	}
	switch rv.Kind() {
	case reflect.Slice, reflect.Array, reflect.Map:
		return strconv.Itoa(rv.Len()) + " 件"
	}
	if l, ok := v.(interface{ Len() int }); ok {
		return strconv.Itoa(l.Len()) + " 件"
	}
	return "値"
}

func boolShape(b, show bool) string {
	if !show {
		return "値"
	}
	if b {
		return "true"
	}
	return "false"
}

func intShape(n int64, show bool) string {
	switch {
	case show:
		return strconv.FormatInt(n, 10)
	case n < 0:
		return "負の数"
	case n == 0:
		return "0"
	}
	return strconv.Itoa(len(strconv.FormatInt(n, 10))) + " 桁の数"
}

func bigShape(n *big.Int, show bool) string {
	switch {
	case show:
		return n.String()
	case n.Sign() < 0:
		return "負の数"
	case n.Sign() == 0:
		return "0"
	}
	return strconv.Itoa(len(n.String())) + " 桁の数"
}

func strShape(s string) string {
	if s == "" {
		return "空の文字列"
	}
	return strconv.Itoa(utf8.RuneCountInString(s)) + " 文字"
}

// lookDetail は足す文（見る引数が分からなければ空文字）。候補が 2 つ以上でも、エラーの場所が引数の名前（table:3 など）ならその 1 つにする。
func lookDetail(spec, code string, args []any, where *string) string {
	head, tail, _ := strings.Cut(spec, "|")
	at := ""
	for _, kv := range strings.Split(tail, " ") {
		if k, v, ok := strings.Cut(kv, "="); ok && k == code {
			at = v
		}
	}
	if at == "" {
		return ""
	}
	names := strings.Split(head, ",")
	var idx []int
	for _, x := range strings.Split(at, ".") {
		i, err := strconv.Atoi(x)
		if err != nil || i >= len(names) || i >= len(args) {
			return ""
		}
		idx = append(idx, i)
	}
	if where != nil {
		w, _, _ := strings.Cut(*where, ":")
		var hit []int
		for _, i := range idx {
			if strings.TrimRight(names[i], "=-") == w {
				hit = append(hit, i)
			}
		}
		if len(hit) > 0 {
			idx = hit
		}
	}
	out := make([]string, 0, len(idx))
	for _, i := range idx {
		n := names[i]
		if strings.HasSuffix(n, "-") {
			out = append(out, n[:len(n)-1])
		} else {
			out = append(out, strings.TrimRight(n, "=")+": "+shape(args[i], strings.HasSuffix(n, "=")))
		}
	}
	return lookMark + strings.Join(out, "、") + "）"
}

// Look は公開の関数の出入口で、エラーが返ったときだけ呼ぶ。spec は番号の定数と同じファイルにある内部用の指定、args は関数の引数（指定の `|` の左と同じ順）。
// 中で別の公開の関数を呼んでいるときは、いちばん外側（利用者が呼んだ関数）の引数で書き直す。文を「（引数 」の前で切ってから付け直す。
// 番号の無いエラーには付けない。例外の型・番号・種類・場所は変えず、文だけを変える（元のエラーはそのまま返す）。
func Look(err error, spec string, args ...any) error {
	for e := err; e != nil; e = errors.Unwrap(e) {
		c, ok := e.(interface{ ErrorCode() string })
		if !ok || c.ErrorCode() == "" {
			continue
		}
		rv := reflect.ValueOf(e)
		if rv.Kind() != reflect.Ptr || rv.IsNil() || rv.Elem().Kind() != reflect.Struct {
			return err
		}
		st := rv.Elem()
		var where *string
		if f := st.FieldByName("Where"); f.IsValid() && f.Kind() == reflect.Ptr && f.Type().Elem().Kind() == reflect.String && !f.IsNil() {
			w := f.Elem().String()
			where = &w
		}
		add := lookDetail(spec, c.ErrorCode(), args, where)
		if f := st.FieldByName("Message"); f.IsValid() && f.Kind() == reflect.String && f.CanSet() {
			msg, _, _ := strings.Cut(f.String(), lookMark)
			f.SetString(msg + add)
		} else if f := st.FieldByName("Detail"); f.IsValid() && f.Kind() == reflect.String && f.CanSet() {
			f.SetString(add)
		}
		return err
	}
	return err
}
