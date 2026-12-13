package validate

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"validate.rule.check_rules": fn("table", "int", func(a A) (any, error) { return RuleCheckRules(a.T(0)) }),
	"validate.rule.check_value": fn("string string list:string", "int", func(a A) (any, error) {
		return RuleCheckValue(a.S(0), a.S(1), a.SL(2))
	}),
	"validate.rule.reasons": fn("", "table", func(a A) (any, error) { return RuleReasons() }),
	"validate.table.check":  fn("table table string", "table", func(a A) (any, error) { return TableCheck(a.T(0), a.T(1), a.S(2)) }),
	"validate.table.check_ref": fn("table list:string table list:string string", "table", func(a A) (any, error) {
		return TableCheckRef(a.T(0), a.SL(1), a.T(2), a.SL(3), a.S(4))
	}),
	"validate.table.check_rows": fn("table table string", "table", func(a A) (any, error) { return TableCheckRows(a.T(0), a.T(1), a.S(2)) }),
	"validate.table.check_sum":  fn("table table string", "table", func(a A) (any, error) { return TableCheckSum(a.T(0), a.T(1), a.S(2)) }),
	"validate.table.find_duplicates": fn("table list:string string", "table", func(a A) (any, error) {
		return TableFindDuplicates(a.T(0), a.SL(1), a.S(2))
	}),
	"validate.table.summary":         fn("table", "table", func(a A) (any, error) { return TableSummary(a.T(0)) }),
	"validate.value.compare_decimal": fn("string string", "int", func(a A) (any, error) { return ValueCompareDecimal(a.S(0), a.S(1)) }),
	"validate.value.is_charset":      fn("string int", "bool", func(a A) (any, error) { return ValueIsCharset(a.S(0), a.I(1)) }),
	"validate.value.is_date":         fn("string enum", "bool", func(a A) (any, error) { return ValueIsDate(a.S(0), a.I(1)) }),
	"validate.value.is_decimal":      fn("string int int", "bool", func(a A) (any, error) { return ValueIsDecimal(a.S(0), a.I(1), a.I(2)) }),
	"validate.value.is_email":        fn("string enum", "bool", func(a A) (any, error) { return ValueIsEmail(a.S(0), a.I(1)) }),
	"validate.value.is_integer":      fn("string", "bool", func(a A) (any, error) { return ValueIsInteger(a.S(0)) }),
	"validate.value.is_postal":       fn("string enum", "bool", func(a A) (any, error) { return ValueIsPostal(a.S(0), a.I(1)) }),
	"validate.value.is_time":         fn("string enum", "bool", func(a A) (any, error) { return ValueIsTime(a.S(0), a.I(1)) }),
	"validate.value.is_year_month":   fn("string", "bool", func(a A) (any, error) { return ValueIsYearMonth(a.S(0)) }),
	"validate.value.matches_mask":    fn("string string", "bool", func(a A) (any, error) { return ValueMatchesMask(a.S(0), a.S(1)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 19 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"validate_rule.tsv", "validate_table.tsv", "validate_value.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 1000 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
