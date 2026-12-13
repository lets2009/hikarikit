package delta

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"delta.diff.added":           fn("table table string", "table", func(a A) (any, error) { return DiffAdded(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.changed_columns": fn("table table string", "table", func(a A) (any, error) { return DiffChangedColumns(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.changed_rows":    fn("table table string", "table", func(a A) (any, error) { return DiffChangedRows(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.deleted":         fn("table table string", "table", func(a A) (any, error) { return DiffDeleted(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.diff":            fn("table table string", "table", func(a A) (any, error) { return DiffDiff(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.is_same":         fn("table table string", "bool", func(a A) (any, error) { return DiffIsSame(a.T(0), a.T(1), a.S(2)) }),
	"delta.diff.summary":         fn("table table string", "list:int", func(a A) (any, error) { return DiffSummary(a.T(0), a.T(1), a.S(2)) }),
}

func TestVectors(t *testing.T) {
	if len(fns) != 7 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, []string{"delta_diff.tsv"}, fns, 1, nil); n < 300 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
