package number

import (
	"errors"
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
	var e *Error
	if errors.As(err, &e) {
		return "!INVALID"
	}
	return s
}

func digit(n int, err error) string { return run(strconv.Itoa(n), err) }

func b(v bool) string {
	if v {
		return "1"
	}
	return "0"
}

func valid(t *testing.T, kind, s string) bool {
	switch kind {
	case "mynumber":
		return IsValidMyNumber(s)
	case "corporate":
		return IsValidCorporateNumber(s)
	case "invoice":
		return IsValidInvoiceNumber(s)
	case "gtin":
		return IsValidGtin(s)
	case "luhn":
		return IsValidLuhn(s)
	}
	t.Fatal("kind が不明:", kind)
	return false
}

func checkDigit(t *testing.T, kind, body string) string {
	var n int
	var err error
	switch kind {
	case "mynumber":
		n, err = MyNumberCheckDigit(body)
	case "corporate":
		n, err = CorporateNumberCheckDigit(body)
	case "gtin":
		n, err = GtinCheckDigit(body)
	case "luhn":
		n, err = LuhnCheckDigit(body)
	default:
		t.Fatal("kind が不明:", kind)
	}
	return digit(n, err)
}

func TestValid(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "number_valid.tsv") {
		c.check(r[2], b(valid(t, r[0], r[1])), r[0]+" ["+r[1]+"]")
	}
	c.report(t)
}

func TestCheckDigit(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "number_check.tsv") {
		c.check(r[2], checkDigit(t, r[0], r[1]), r[0]+" ["+r[1]+"]")
	}
	c.report(t)
}

func TestNormalize(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "number_normalize.tsv") {
		c.check(r[1], Normalize(r[0]), "["+r[0]+"]")
	}
	c.report(t)
	if !IsValidInvoiceNumber(Normalize("Ｔ７０００－０１２０－５０００２")) {
		t.Error("全角のインボイス番号")
	}
}

func TestPhone(t *testing.T) {
	var c checker
	n := 0
	for _, r := range vectors.TSV(t, "number_phone.tsv") {
		s, err := FormatPhone(r[0])
		c.check(r[1], run(s, err), "["+r[0]+"]")
		if IsValidPhone(r[0]) == strings.HasPrefix(r[1], "!") {
			c.ng = append(c.ng, "IsValidPhone ["+r[0]+"]")
		}
		n++
	}
	c.report(t)
	if n <= 400 {
		t.Errorf("正解表が少なすぎる: %d", n)
	}
	if IsValidPhone("") {
		t.Error("空")
	}
}

func TestPostal(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "number_postal.tsv") {
		s, err := FormatPostalCode(r[0])
		c.check(r[1], run(s, err), "["+r[0]+"]")
	}
	c.report(t)
}

func TestFalseOnEmpty(t *testing.T) {
	if IsValidMyNumber("") || IsValidCorporateNumber("") || IsValidInvoiceNumber("") || IsValidGtin("") || IsValidLuhn("") {
		t.Error("空は偽")
	}
}

func TestLocalGovernmentCode(t *testing.T) {
	var c checker
	n := 0
	for _, r := range vectors.TSV(t, "code_lg.tsv") {
		c.check(r[1], b(IsValidLocalGovernmentCode(r[0])), "lg ["+r[0]+"]")
		n++
	}
	for _, r := range vectors.TSV(t, "code_lg_check.tsv") {
		v, err := LocalGovernmentCodeCheckDigit(r[0])
		c.check(r[1], digit(v, err), "lg cd ["+r[0]+"]")
	}
	c.report(t)
	if n <= 1900 {
		t.Errorf("正解表が少なすぎる: %d", n)
	}
}

func TestSchoolCode(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "code_school.tsv") {
		c.check(r[1], b(IsValidSchoolCode(r[0])), "school strict ["+r[0]+"]")
		c.check(r[2], b(IsValidSchoolCodeLenient(r[0], true)), "school lenient ["+r[0]+"]")
	}
	for _, r := range vectors.TSV(t, "code_school_check.tsv") {
		v, err := SchoolCodeCheckDigit(r[0])
		c.check(r[1], digit(v, err), "school cd ["+r[0]+"]")
	}
	c.report(t)
}

func TestInsurerAndPrefecture(t *testing.T) {
	var c checker
	for _, r := range vectors.TSV(t, "code_insurer.tsv") {
		c.check(r[1], b(IsValidInsurerNumber(r[0])), "insurer ["+r[0]+"]")
	}
	for _, r := range vectors.TSV(t, "code_prefecture.tsv") {
		name, ok := PrefectureName(r[0])
		if !ok {
			name = "!INVALID"
		}
		c.check(r[1], name, "pref ["+r[0]+"]")
	}
	v, err := InsurerNumberCheckDigit("011300")
	c.check("!INVALID", digit(v, err), "insurer cd 6")
	v, err = InsurerNumberCheckDigit("0113001")
	c.check("2", digit(v, err), "insurer cd")
	c.report(t)
}
