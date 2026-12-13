package doitsu

import (
	"fmt"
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

// list は実行役の list（| 区切り。\| \\ を戻す）。
func list(s string) []string {
	var out []string
	var cur strings.Builder
	for i := 0; i < len(s); i++ {
		c := s[i]
		switch {
		case c == '\\' && i+1 < len(s):
			i++
			cur.WriteByte(s[i])
		case c == '|':
			out = append(out, cur.String())
			cur.Reset()
		default:
			cur.WriteByte(c)
		}
	}
	return append(out, cur.String())
}

func join(rows [][]string) string {
	out := make([]string, len(rows))
	for i, r := range rows {
		out[i] = strings.Join(r, "|")
	}
	return strings.Join(out, ";")
}

func TestScorePair(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "doitsu_score_pair.tsv") {
		n++
		p, err := Pair(list(r[0]), list(r[1]), r[2])
		c.check(r[3], run(p.String(), err), fmt.Sprintf("pair 行 %d spec=%s", n, r[2]))
	}
	c.report(t, n)
}

func TestClusterGroup(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "doitsu_cluster_group.tsv") {
		n++
		rows, err := Group(table(r[0]), r[1])
		var l [][]string
		for _, x := range rows {
			l = append(l, x.List())
		}
		c.check(r[2], run(join(l), err), fmt.Sprintf("group 行 %d spec=%s", n, r[1]))
	}
	c.report(t, n)
}

func TestClusterPairs(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "doitsu_cluster_pairs.tsv") {
		n++
		rows, err := Pairs(table(r[0]), r[1])
		var l [][]string
		for _, x := range rows {
			l = append(l, x.List())
		}
		c.check(r[2], run(join(l), err), fmt.Sprintf("pairs 行 %d spec=%s", n, r[1]))
	}
	c.report(t, n)
}

func TestUsageExample(t *testing.T) {
	master := [][]string{
		{"C0001", "サンプル商事株式会社", "サンプルショウジ", "03-0000-1234", "000-0001", "架空市中央区1丁目2番3号"},
		{"C0002", "株式会社サンプル商事", "さんぷるしょうじ", "0300001234", "0000001", "架空市中央区1-2-3サンプルビル"},
		{"C0003", "サンプル商会", "サンプルショウカイ", "03-0000-1299", "000-0001", "架空市中央区1-2-9"},
	}
	f := "fields=2:company:50,3:kana:20,4:phone:20,6:address:10"
	p, err := Pair(master[0], master[1], f)
	if err != nil || p.String() != "95|2:100,3:100,4:100,6:50" {
		t.Fatalf("pair: %v %v", p, err)
	}
	g, err := Group(master, f+";threshold=80;block=2:company:2,4:phone:4")
	if err != nil || g[0].Cluster != 1 || g[1].Cluster != 1 || g[2].Cluster != 3 {
		t.Fatalf("group: %v %v", g, err)
	}
}

func TestInvalidSpec(t *testing.T) {
	if _, err := Pair([]string{"a"}, []string{"a"}, "threshold=80"); KindOf(err) != KindInvalid {
		t.Fatal("fields の無い spec は INVALID のはず")
	}
	if _, err := Group([][]string{{"a"}}, "fields=2:exact:1"); KindOf(err) != KindInvalid {
		t.Fatal("列が表の幅を超えるのは INVALID のはず")
	}
}
