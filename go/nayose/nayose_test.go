package nayose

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

func atoi(s string) int {
	v, err := strconv.Atoi(s)
	if err != nil {
		panic(err)
	}
	return v
}

func TestConstants(t *testing.T) {
	if Standard != 63 || Loose != 255 {
		t.Fatal("定数が違います")
	}
	if Width|Compat|Kanji|Space|Case|Hyphen != Standard || Standard|Symbol|KanaLoose != Loose {
		t.Fatal("定数の組み合わせが違います")
	}
}

func TestText(t *testing.T) {
	c := &checker{}
	n := 0
	for _, file := range []string{"nayose_text.tsv", "nayose_text_table.tsv"} {
		for _, r := range vectors.TSV(t, file) {
			n++
			c.check(r[2], run(NormalizeText(r[0], atoi(r[1]))), fmt.Sprintf("%s [%s] flags=%s", file, r[0], r[1]))
		}
	}
	c.report(t, n)
}

func TestStandardKanji(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_kanji.tsv") {
		n++
		c.check(r[1], StandardKanji(r[0]), fmt.Sprintf("kanji [%s]", r[0]))
	}
	c.report(t, n)
}

func TestCompany(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_company.tsv") {
		n++
		c.check(r[3], run(NormalizeCompany(r[0], atoi(r[1]), atoi(r[2]))), fmt.Sprintf("company [%s] flags=%s mode=%s", r[0], r[1], r[2]))
	}
	c.report(t, n)
}

func TestCompanyParts(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_company_parts.tsv") {
		n++
		p := CompanyPartsOf(r[0])
		c.check(r[1]+"\t"+r[2]+"\t"+r[3], fmt.Sprintf("%d\t%d\t%s", p.Type, p.Position, p.Body), fmt.Sprintf("parts [%s]", r[0]))
	}
	c.report(t, n)
}

func TestPerson(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_person.tsv") {
		n++
		c.check(r[2], run(NormalizePerson(r[0], atoi(r[1]))), fmt.Sprintf("person [%s] flags=%s", r[0], r[1]))
	}
	c.report(t, n)
}

func TestKana(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_kana.tsv") {
		n++
		c.check(r[2], run(NormalizeKana(r[0], atoi(r[1]))), fmt.Sprintf("kana [%s] flags=%s", r[0], r[1]))
	}
	c.report(t, n)
}

func TestAddress(t *testing.T) {
	c := &checker{}
	n := 0
	for _, r := range vectors.TSV(t, "nayose_address.tsv") {
		n++
		c.check(r[2], run(NormalizeAddress(r[0], atoi(r[1]))), fmt.Sprintf("address [%s] flags=%s", r[0], r[1]))
	}
	c.report(t, n)
}

func TestOutOfRange(t *testing.T) {
	cases := []func() error{
		func() error { _, e := NormalizeText("a", -1); return e },
		func() error { _, e := NormalizeText("a", 256); return e },
		func() error { _, e := NormalizeCompany("a", 0, 3); return e },
		func() error { _, e := NormalizeCompany("a", 0, -1); return e },
		func() error { _, e := NormalizeCompany("a", 256, 0); return e },
		func() error { _, e := NormalizePerson("a", 256); return e },
		func() error { _, e := NormalizeKana("a", -1); return e },
		func() error { _, e := NormalizeAddress("a", 256); return e },
	}
	for i, f := range cases {
		if KindOf(f()) != KindInvalid {
			t.Errorf("ケース %d: KindInvalid になりません", i)
		}
	}
	if KindOf(nil) != 0 || KindInvalid.String() != "INVALID" {
		t.Error("KindOf・String が違います")
	}
}

func TestSupplementary(t *testing.T) {
	// 𠮷（U+20BB7）は 1 文字として扱われ、吉に置き換わる
	if got := StandardKanji("𠮷田"); got != "吉田" {
		t.Errorf("𠮷田 → %s", got)
	}
}
