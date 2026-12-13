package codemap

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"codemap.map.apply":     fn("string table string", "string", func(a A) (any, error) { return MapApply(a.S(0), a.T(1), a.S(2)) }),
	"codemap.map.apply_all": fn("list:string table string", "list:string", func(a A) (any, error) { return MapApplyAll(a.SL(0), a.T(1), a.S(2)) }),
	"codemap.map.apply_column": fn("table int table string", "table", func(a A) (any, error) {
		return MapApplyColumn(a.T(0), a.I(1), a.T(2), a.S(3))
	}),
	"codemap.map.check":         fn("table string", "table", func(a A) (any, error) { return MapCheck(a.T(0), a.S(1)) }),
	"codemap.map.compose":       fn("table table string", "table", func(a A) (any, error) { return MapCompose(a.T(0), a.T(1), a.S(2)) }),
	"codemap.map.find_cycles":   fn("table string", "table", func(a A) (any, error) { return MapFindCycles(a.T(0), a.S(1)) }),
	"codemap.map.invert":        fn("table string", "table", func(a A) (any, error) { return MapInvert(a.T(0), a.S(1)) }),
	"codemap.map.many_to_one":   fn("table string", "table", func(a A) (any, error) { return MapManyToOne(a.T(0), a.S(1)) }),
	"codemap.map.normalize_key": fn("string int", "string", func(a A) (any, error) { return NormalizeKey(a.S(0), a.I(1)) }),
	"codemap.map.one_to_many":   fn("table string", "table", func(a A) (any, error) { return MapOneToMany(a.T(0), a.S(1)) }),
	"codemap.map.unmapped":      fn("list:string table string", "list:string", func(a A) (any, error) { return MapUnmapped(a.SL(0), a.T(1), a.S(2)) }),
	"codemap.map.unused":        fn("list:string table string", "list:string", func(a A) (any, error) { return MapUnused(a.SL(0), a.T(1), a.S(2)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 12 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, []string{"codemap_apply.tsv", "codemap_check.tsv"}, fns, 1, nil); n < 500 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
