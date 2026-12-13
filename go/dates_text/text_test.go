package datestext

import (
	"testing"
	"time"

	cal "mileage-techno.com/hikarikit/dates_calc"
	"mileage-techno.com/hikarikit/internal/vectors"
)

// D は正解表の日付の引数。存在しない日は INVALID。
func D(s string) time.Time {
	return vectors.Must(cal.DateOf(vectors.Must(cal.ParseISO(s))))
}

func classify(err error) string {
	if k := cal.KindName(err); k != "" {
		return "!" + k
	}
	panic(err)
}

func TestDatesTextVectors(t *testing.T) {
	I := vectors.Int
	fns := map[string]vectors.Fn{
		"dates.text.parse_date":  func(a [5]string) any { return vectors.Must(ParseDate(a[0])) },
		"dates.text.format_date": func(a [5]string) any { return vectors.Must(FormatDate(D(a[0]), a[1])) },
		"dates.text.format_range": func(a [5]string) any {
			return vectors.Must(FormatRange(D(a[0]), D(a[1]), I(a[2])))
		},
		"dates.text.parse_year_month":  func(a [5]string) any { return vectors.Must(ParseYearMonth(a[0])) },
		"dates.text.format_year_month": func(a [5]string) any { return vectors.Must(FormatYearMonth(a[0], I(a[1]))) },
	}
	n := vectors.RunFunctions(t, []string{"dates_ext_text_parse.tsv", "dates_ext_text_format.tsv"}, fns, classify)
	if n < 1000 {
		t.Errorf("照合した行が少なすぎます: %d", n)
	}
	t.Logf("照合した行: %d", n)
}

func TestAPI(t *testing.T) {
	d, err := ParseDate("令和8年12月10日（木）")
	if err != nil || !d.Equal(time.Date(2026, 12, 10, 0, 0, 0, 0, time.UTC)) {
		t.Errorf("ParseDate: %v %v", d, err)
	}
	s, _ := FormatDate(d, `ggge年m月d日(aaa)`)
	if s != "令和8年12月10日(木)" {
		t.Errorf("FormatDate: %s", s)
	}
	if _, err := ParseDate("２０２６年２月３０日"); cal.KindName(err) != "INVALID" {
		t.Errorf("存在しない日は INVALID: %v", err)
	}
	if _, err := ParseDate("あした"); cal.KindName(err) != "PARSE" {
		t.Errorf("読めない形は PARSE: %v", err)
	}
}
