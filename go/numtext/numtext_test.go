package numtext

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

var tables = []string{"numtext_parse.tsv", "numtext_kanji.tsv", "numtext_format.tsv"}

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"numtext.parse.amount": fn("string enum", "long", func(a A) (any, error) { return ParseAmount(a.S(0), a.I(1)) }),
	"numtext.parse.fixed":  fn("string int enum", "long", func(a A) (any, error) { return ParseFixed(a.S(0), a.I(1), a.I(2)) }),
	"numtext.kanji.parse":  fn("string", "long", func(a A) (any, error) { return KanjiParse(a.S(0)) }),
	"numtext.kanji.to_positional": fn("long", "string", func(a A) (any, error) {
		return KanjiToPositional(a.L(0))
	}),
	"numtext.format.fixed":    fn("long int bool", "string", func(a A) (any, error) { return FormatFixed(a.L(0), a.I(1), a.B(2)) }),
	"numtext.format.negative": fn("long enum", "string", func(a A) (any, error) { return FormatNegative(a.L(0), a.I(1)) }),
	"numtext.format.man_oku":  fn("long enum", "string", func(a A) (any, error) { return FormatManOku(a.L(0), a.I(1)) }),
	"numtext.format.to_unit": fn("long enum int enum", "long", func(a A) (any, error) {
		return FormatToUnit(a.L(0), a.I(1), a.I(2), a.I(3))
	}),
	"numtext.format.from_unit": fn("long int enum enum", "long", func(a A) (any, error) {
		return FormatFromUnit(a.L(0), a.I(1), a.I(2), a.I(3))
	}),
	"numtext.fixed.rescale": fn("long int int enum", "long", func(a A) (any, error) {
		return FixedRescale(a.L(0), a.I(1), a.I(2), a.I(3))
	}),
}

func TestVectors(t *testing.T) {
	if len(fns) != 10 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
