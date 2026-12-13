package migrate

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"migrate.convert.apply": fn("table table string", "table", func(a A) (any, error) { return ConvertApply(a.T(0), a.T(1), a.S(2)) }),
	"migrate.convert.apply_column": fn("table int string list:string string", "table", func(a A) (any, error) {
		return ConvertApplyColumn(a.T(0), a.I(1), a.S(2), a.SL(3), a.S(4))
	}),
	"migrate.convert.check_defs":    fn("table int", "int", func(a A) (any, error) { return ConvertCheckDefs(a.T(0), a.I(1)) }),
	"migrate.convert.errors":        fn("table table string", "table", func(a A) (any, error) { return ConvertErrors(a.T(0), a.T(1), a.S(2)) }),
	"migrate.convert.find_overflow": fn("table table string", "table", func(a A) (any, error) { return ConvertFindOverflow(a.T(0), a.T(1), a.S(2)) }),
	"migrate.convert.kinds":         fn("", "list:string", func(a A) (any, error) { return ConvertKinds() }),
	"migrate.convert.value":         fn("string string list:string", "string", func(a A) (any, error) { return ConvertValue(a.S(0), a.S(1), a.SL(2)) }),
	"migrate.value.fit_decimal": fn("string int int enum", "string", func(a A) (any, error) {
		return ValueFitDecimal(a.S(0), a.I(1), a.I(2), a.I(3))
	}),
	"migrate.value.fit_int": fn("string int bool", "string", func(a A) (any, error) { return ValueFitInt(a.S(0), a.I(1), a.B(2)) }),
	"migrate.value.fit_text": fn("string int enum enum", "string", func(a A) (any, error) {
		return ValueFitText(a.S(0), a.I(1), a.I(2), a.I(3))
	}),
	"migrate.value.is_blank": fn("string", "bool", func(a A) (any, error) { return ValueIsBlank(a.S(0)) }),
	"migrate.value.length":   fn("string enum", "int", func(a A) (any, error) { return ValueLength(a.S(0), a.I(1)) }),
	"migrate.value.pad":      fn("string int string enum", "string", func(a A) (any, error) { return ValuePad(a.S(0), a.I(1), a.S(2), a.I(3)) }),
	"migrate.value.parse_bool": fn("string", "bool", func(a A) (any, error) {
		r, err := ValueParseBool(a.S(0))
		if r == nil {
			return nil, err
		}
		return *r, err
	}),
	"migrate.value.parse_number": fn("string enum", "string", func(a A) (any, error) { return ValueParseNumber(a.S(0), a.I(1)) }),
	"migrate.value.set_scale":    fn("string int enum", "string", func(a A) (any, error) { return ValueSetScale(a.S(0), a.I(1), a.I(2)) }),
	"migrate.value.split_part":   fn("string string int", "string", func(a A) (any, error) { return ValueSplitPart(a.S(0), a.S(1), a.I(2)) }),
	"migrate.value.substr":       fn("string int int", "string", func(a A) (any, error) { return ValueSubstr(a.S(0), a.I(1), a.I(2)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 18 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"migrate_blank_bool.tsv", "migrate_convert_table.tsv", "migrate_convert_value.tsv", "migrate_number.tsv", "migrate_text.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 1000 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
