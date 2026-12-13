package aggregate

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_aggregate.go と同じ形。
var tables = []string{"aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv"}

var fns = map[string]vectors.WFn{
	"aggregate.period.period_of":    {Types: "string enum string", Ret: "string", Call: func(a A) (any, error) { return PeriodOf(a.S(0), a.I(1), a.S(2)) }},
	"aggregate.period.list_periods": {Types: "string string enum string", Ret: "list:string", Call: func(a A) (any, error) { return ListPeriods(a.S(0), a.S(1), a.I(2), a.S(3)) }},
	"aggregate.period.by_period":    {Types: "table enum string", Ret: "table", Call: func(a A) (any, error) { return ByPeriod(a.T(0), a.I(1), a.S(2)) }},
	"aggregate.age.age_band":        {Types: "int int int", Ret: "string", Call: func(a A) (any, error) { return AgeBand(a.I(0), a.I(1), a.I(2)) }},
	"aggregate.age.by_age_band":     {Types: "list:string string int int", Ret: "table", Call: func(a A) (any, error) { return ByAgeBand(a.SL(0), a.S(1), a.I(2), a.I(3)) }},
	"aggregate.histogram.bins":      {Types: "list:string string", Ret: "table", Call: func(a A) (any, error) { return Bins(a.SL(0), a.S(1)) }},
	"aggregate.histogram.class_of":  {Types: "string string string int", Ret: "list:string", Call: func(a A) (any, error) { return ClassOf(a.S(0), a.S(1), a.S(2), a.I(3)) }},
	"aggregate.cross.crosstab":      {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return Crosstab(a.T(0), a.S(1)) }},
	"aggregate.group.group_by":      {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return GroupBy(a.T(0), a.S(1)) }},
}

func TestVectors(t *testing.T) {
	if len(fns) != 9 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	t.Logf("%d 件を照合", n)
}
