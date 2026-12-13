package tsugo

import (
	"fmt"
	"strconv"
	"strings"
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type checker struct{ ng []string }

func (c *checker) check(expect, got, label string) {
	if expect != got {
		c.ng = append(c.ng, fmt.Sprintf("%s\n  期待=[%s]\n  結果=[%s]", label, expect, got))
	}
}

func (c *checker) report(t *testing.T, count int) {
	t.Helper()
	if count == 0 {
		t.Fatal("正解表が空です")
	}
	if len(c.ng) > 0 {
		n := c.ng
		if len(n) > 20 {
			n = n[:20]
		}
		t.Errorf("%d 件の不一致\n%s", len(c.ng), strings.Join(n, "\n"))
	}
}

// run は成功なら結果、*Error なら "!INVALID"。
func run(s string, err error) string {
	if KindOf(err) == KindInvalid {
		return "!INVALID"
	}
	if err != nil {
		panic(err)
	}
	return s
}

// table は実行役の table（行 ; 列 |。セルの中は \; \| \\）。
func table(s string) [][]string {
	if s == "" {
		return nil
	}
	var rows [][]string
	var row []string
	var cur strings.Builder
	for i := 0; i < len(s); i++ {
		c := s[i]
		switch {
		case c == '\\' && i+1 < len(s):
			i++
			cur.WriteByte(s[i])
		case c == '|':
			row = append(row, cur.String())
			cur.Reset()
		case c == ';':
			row = append(row, cur.String())
			rows = append(rows, row)
			row = nil
			cur.Reset()
		default:
			cur.WriteByte(c)
		}
	}
	row = append(row, cur.String())
	return append(rows, row)
}

func formatRows(rows []Row) string {
	out := make([]string, len(rows))
	for i, r := range rows {
		out[i] = strings.Join(r.List(), "|")
	}
	return strings.Join(out, ";")
}

func TestReconcile(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "tsugo_reconcile.tsv") {
		n++
		rows, err := Reconcile(table(r[0]), table(r[1]), r[2])
		c.check(r[3], run(formatRows(rows), err), fmt.Sprintf("reconcile 行 %d spec=%s", n, r[2]))
	}
	c.report(t, n)
}

func TestSummary(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "tsugo_summary.tsv") {
		n++
		var st []string
		for _, x := range table(r[0]) {
			st = append(st, x[0])
		}
		s, err := Summary(st)
		c.check(r[1], run(s, err), fmt.Sprintf("summary [%s]", r[0]))
	}
	c.report(t, n)
}

func TestFind(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "tsugo_find.tsv") {
		n++
		var amounts []int64
		if r[0] != "" {
			for _, x := range strings.Split(r[0], "|") {
				v, _ := strconv.ParseInt(x, 10, 64)
				amounts = append(amounts, v)
			}
		}
		target, _ := strconv.ParseInt(r[1], 10, 64)
		idx, err := Find(amounts, target, r[2])
		parts := make([]string, len(idx))
		for i, x := range idx {
			parts[i] = strconv.Itoa(x)
		}
		c.check(r[3], run(strings.Join(parts, "|"), err), fmt.Sprintf("find [%s] target=%s spec=%s", r[0], r[1], r[2]))
	}
	c.report(t, n)
}

func TestNorm(t *testing.T) {
	rows, err := Reconcile([][]string{{"㈱サンプル商事"}}, [][]string{{"（株）サンプル商事"}}, "key=1:1;norm=63")
	if err != nil || rows[0].Status != Match {
		t.Fatalf("norm=63 で一致するはず: %v %v", rows, err)
	}
	rows, _ = Reconcile([][]string{{"㈱サンプル商事"}}, [][]string{{"（株）サンプル商事"}}, "key=1:1")
	if rows[0].Status != Left {
		t.Fatal("norm なしでは一致しないはず")
	}
}

func TestInvalid(t *testing.T) {
	if _, err := Reconcile([][]string{{"a"}}, [][]string{{"a"}}, "cmp=1:1:text:0"); KindOf(err) != KindInvalid {
		t.Fatal("key なしは INVALID")
	}
	if _, err := Find([]int64{1}, 1, "max=0"); KindOf(err) != KindInvalid {
		t.Fatal("max=0 は INVALID")
	}
}

func TestFindDefault(t *testing.T) {
	idx, err := Find([]int64{3000, 5000, 2000, 7000}, 17000, "")
	if err != nil || fmt.Sprint(idx) != "[1 2 3 4]" {
		t.Fatalf("%v %v", idx, err)
	}
}
