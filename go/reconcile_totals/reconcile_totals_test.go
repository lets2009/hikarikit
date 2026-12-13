package reconciletotals

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"reconcile_totals.total.block_hashes": fn("table int string", "table", func(a A) (any, error) { return TotalBlockHashes(a.T(0), a.I(1), a.S(2)) }),
	"reconcile_totals.total.column_hash":  fn("table int string", "string", func(a A) (any, error) { return TotalColumnHash(a.T(0), a.I(1), a.S(2)) }),
	"reconcile_totals.total.column_hash_ordered": fn("table int string", "string", func(a A) (any, error) {
		return TotalColumnHashOrdered(a.T(0), a.I(1), a.S(2))
	}),
	"reconcile_totals.total.column_sum":     fn("table int string", "string", func(a A) (any, error) { return TotalColumnSum(a.T(0), a.I(1), a.S(2)) }),
	"reconcile_totals.total.compare_totals": fn("table table", "table", func(a A) (any, error) { return TotalCompareTotals(a.T(0), a.T(1)) }),
	"reconcile_totals.total.control_totals": fn("table string string", "table", func(a A) (any, error) {
		return TotalControlTotals(a.T(0), a.S(1), a.S(2))
	}),
	"reconcile_totals.total.group_totals": fn("table int int string", "table", func(a A) (any, error) {
		return TotalGroupTotals(a.T(0), a.I(1), a.I(2), a.S(3))
	}),
	"reconcile_totals.total.row_hash":   fn("list:string string", "string", func(a A) (any, error) { return TotalRowHash(a.SL(0), a.S(1)) }),
	"reconcile_totals.total.sha256_hex": fn("string", "string", func(a A) (any, error) { return TotalSha256Hex(a.S(0)) }),
	"reconcile_totals.total.table_hash": fn("table string", "string", func(a A) (any, error) { return TotalTableHash(a.T(0), a.S(1)) }),
	"reconcile_totals.total.table_hash_ordered": fn("table string", "string", func(a A) (any, error) {
		return TotalTableHashOrdered(a.T(0), a.S(1))
	}),
	"reconcile_totals.total.unmatched_rows": fn("table table string", "table", func(a A) (any, error) {
		return TotalUnmatchedRows(a.T(0), a.T(1), a.S(2))
	}),
}

func TestVectors(t *testing.T) {
	if len(fns) != 12 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	tables := []string{"reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv"}
	if n := vectors.CheckWire(t, tables, fns, 1, nil); n < 300 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}

func TestControlTotalsDistinctSkipsBlank(t *testing.T) {
	r, err := TotalControlTotals([][]string{{"a"}, {""}, {"a"}, {"b"}}, "cols=1:distinct", "")
	if err != nil || len(r) != 2 || r[1][2] != "2" {
		t.Errorf("distinct は空を数えない: %v %v", r, err)
	}
}
