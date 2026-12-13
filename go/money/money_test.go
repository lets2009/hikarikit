package money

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
		c.ng = append(c.ng, fmt.Sprintf("%s 期待=%s 結果=%s", label, expect, got))
	}
}

func (c *checker) report(t *testing.T) {
	t.Helper()
	if len(c.ng) > 0 {
		t.Errorf("%d 件の不一致\n%s", len(c.ng), strings.Join(c.ng, "\n"))
	}
}

// run は成功なら結果、*Error なら "!INVALID"。
func run(s string, err error) string {
	if KindOf(err) != 0 {
		return "!INVALID"
	}
	return s
}

func i64(s string) int64 {
	v, err := strconv.ParseInt(s, 10, 64)
	if err != nil {
		panic(err)
	}
	return v
}

func s64(v int64, err error) string { return run(strconv.FormatInt(v, 10), err) }

func TestRound(t *testing.T) {
	var c checker
	rows := vectors.TSV(t, "money_round.tsv")
	for _, r := range rows {
		for m := 0; m < 4; m++ {
			mode, _ := RoundingOfCode(m)
			c.check(r[2+m], s64(Round(i64(r[0]), i64(r[1]), mode)), fmt.Sprintf("round %s/%s %s", r[0], r[1], mode))
		}
	}
	t.Log("端数処理", len(rows), "行")
	c.report(t)
}

func TestTaxOfNet(t *testing.T) {
	var c checker
	rows := vectors.TSV(t, "money_tax.tsv")
	for _, r := range rows {
		net := i64(r[0])
		rate, _ := strconv.Atoi(r[1])
		for m := 0; m < 4; m++ {
			mode, _ := RoundingOfCode(m)
			c.check(r[2+m], s64(TaxOfNet(net, rate, mode)), fmt.Sprintf("tax %d %d%% %s", net, rate, mode))
			if !strings.HasPrefix(r[2+m], "!") {
				c.check(strconv.FormatInt(net+i64(r[2+m]), 10), s64(GrossOfNet(net, rate, mode)), fmt.Sprintf("gross %d", net))
			}
		}
	}
	t.Log("外税", len(rows), "行")
	c.report(t)
}

func TestTaxInGross(t *testing.T) {
	var c checker
	rows := vectors.TSV(t, "money_tax_included.tsv")
	for _, r := range rows {
		gross := i64(r[0])
		rate, _ := strconv.Atoi(r[1])
		for m := 0; m < 4; m++ {
			mode, _ := RoundingOfCode(m)
			c.check(r[2+m], s64(TaxInGross(gross, rate, mode)), fmt.Sprintf("taxIn %d %d%% %s", gross, rate, mode))
			if !strings.HasPrefix(r[2+m], "!") {
				c.check(strconv.FormatInt(gross-i64(r[2+m]), 10), s64(NetOfGross(gross, rate, mode)), fmt.Sprintf("net %d", gross))
			}
		}
	}
	t.Log("内税", len(rows), "行")
	c.report(t)
}

func TestInvoice(t *testing.T) {
	var c checker
	rows := vectors.TSV(t, "money_invoice.tsv")
	for _, r := range rows {
		var lines []Line
		for _, p := range strings.Split(r[0], ";") {
			if p == "" {
				continue
			}
			x := strings.Split(p, ":")
			rate, _ := strconv.Atoi(x[0])
			lines = append(lines, Line{rate, i64(x[1])})
		}
		code, _ := strconv.Atoi(r[2])
		mode, _ := RoundingOfCode(code)
		totals, err := Invoice(lines, r[1] == "1", mode)
		var parts []string
		for _, x := range totals {
			parts = append(parts, fmt.Sprintf("%d:%d:%d:%d", x.Rate, x.Net, x.Tax, x.Gross))
		}
		c.check(r[3], run(strings.Join(parts, ";"), err), fmt.Sprintf("invoice [%s] inclusive=%s mode=%s", r[0], r[1], r[2]))
	}
	t.Log("インボイス", len(rows), "行")
	c.report(t)
}

func TestKanji(t *testing.T) {
	var c checker
	rows := vectors.TSV(t, "money_kanji.tsv")
	for _, r := range rows {
		n := i64(r[0])
		k, err := ToKanji(n)
		c.check(r[1], run(k, err), "kanji "+r[0])
		d, err := ToDaiji(n)
		c.check(r[2], run(d, err), "daiji "+r[0])
		a, err := ReceiptAmount(n)
		c.check(r[3], run(a, err), "receipt "+r[0])
	}
	commas := vectors.TSV(t, "money_commas.tsv")
	for _, r := range commas {
		s, err := WithCommas(i64(r[0]))
		c.check(r[1], run(s, err), "commas "+r[0])
	}
	t.Log("漢数字", len(rows), "行・3 桁区切り", len(commas), "行")
	c.report(t)
}

func TestOthers(t *testing.T) {
	if _, err := RoundingOfCode(4); KindOf(err) != KindInvalid {
		t.Error("RoundingOfCode(4) はエラーのはず")
	}
	if _, err := Round(1, 0, Down); KindOf(err) != KindInvalid {
		t.Error("Round(1, 0) はエラーのはず")
	}
	if v, _ := Round(-3, 2, HalfUp); v != -2 {
		t.Error("Round(-3, 2, HalfUp) =", v)
	}
	// 端数処理の境目: 大きな数でも桁あふれしない
	const max = int64(^uint64(0) >> 1)
	if v, _ := Round(max, 2, HalfUp); v != max/2+1 {
		t.Error("Round(max, 2, HalfUp) =", v)
	}
}
