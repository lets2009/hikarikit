package allocate

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"allocate.split.by_ratio": fn("long list:long enum", "list:long", func(a A) (any, error) { return SplitByRatio(a.L(0), a.LL(1), a.I(2)) }),
	"allocate.split.equal":    fn("long int enum", "list:long", func(a A) (any, error) { return SplitEqual(a.L(0), a.I(1), a.I(2)) }),
	"allocate.split.discount": fn("list:long long enum", "list:long", func(a A) (any, error) { return SplitDiscount(a.LL(0), a.L(1), a.I(2)) }),
	"allocate.split.tax_to_lines": fn("list:long int enum enum", "table", func(a A) (any, error) {
		return SplitTaxToLines(a.LL(0), a.I(1), a.I(2), a.I(3))
	}),
	"allocate.price.line_total": fn("string string enum", "long", func(a A) (any, error) { return PriceLineTotal(a.S(0), a.S(1), a.I(2)) }),
	"allocate.price.apply_rate": fn("long string enum", "long", func(a A) (any, error) { return PriceApplyRate(a.L(0), a.S(1), a.I(2)) }),
	"allocate.price.discount": fn("long enum string enum", "long", func(a A) (any, error) {
		return PriceDiscount(a.L(0), a.I(1), a.S(2), a.I(3))
	}),
	"allocate.price.margin_to_markup": fn("string int enum", "string", func(a A) (any, error) {
		return PriceMarginToMarkup(a.S(0), a.I(1), a.I(2))
	}),
	"allocate.price.markup_to_margin": fn("string int enum", "string", func(a A) (any, error) {
		return PriceMarkupToMargin(a.S(0), a.I(1), a.I(2))
	}),
	"allocate.price.price_from_cost": fn("long enum string enum", "long", func(a A) (any, error) {
		return PricePriceFromCost(a.L(0), a.I(1), a.S(2), a.I(3))
	}),
	"allocate.average.weighted": fn("list:string list:string int enum", "string", func(a A) (any, error) {
		return AverageWeighted(a.SL(0), a.SL(1), a.I(2), a.I(3))
	}),
	"allocate.average.moving": fn("table int enum", "table", func(a A) (any, error) { return AverageMoving(a.T(0), a.I(1), a.I(2)) }),
	"allocate.average.total": fn("table string int enum", "list:string", func(a A) (any, error) {
		return AverageTotal(a.T(0), a.S(1), a.I(2), a.I(3))
	}),
}

func TestVectors(t *testing.T) {
	if len(fns) != 13 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"allocate_split.tsv", "allocate_price.tsv", "allocate_average.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
