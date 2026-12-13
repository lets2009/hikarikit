package ranking

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_ranking.go と同じ形。
var tables = []string{"ranking_abc.tsv", "ranking_rank.tsv"}

var fns = map[string]vectors.WFn{
	"ranking.rank.rank":            {Types: "list:string enum enum", Ret: "list:string", Call: func(a A) (any, error) { return Rank(a.SL(0), a.I(1), a.I(2)) }},
	"ranking.rank.rank_table":      {Types: "table enum enum", Ret: "table", Call: func(a A) (any, error) { return RankTable(a.T(0), a.I(1), a.I(2)) }},
	"ranking.rank.top_n":           {Types: "table int enum bool", Ret: "table", Call: func(a A) (any, error) { return TopN(a.T(0), a.I(1), a.I(2), a.B(3)) }},
	"ranking.rank.percent_rank":    {Types: "list:string string int enum", Ret: "string", Call: func(a A) (any, error) { return nullable(PercentRank(a.SL(0), a.S(1), a.I(2), a.I(3))) }},
	"ranking.rank.deviation_score": {Types: "list:string int enum", Ret: "list:string", Call: func(a A) (any, error) { return DeviationScore(a.SL(0), a.I(1), a.I(2)) }},
	"ranking.abc.classify":         {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return AbcClassify(a.T(0), a.S(1)) }},
	"ranking.abc.summary":          {Types: "table int enum", Ret: "table", Call: func(a A) (any, error) { return nullable(AbcSummary(a.T(0), a.I(1), a.I(2))) }},
	"ranking.abc.pareto_count":     {Types: "list:string string", Ret: "int", Call: func(a A) (any, error) { return nullable(AbcParetoCount(a.SL(0), a.S(1))) }},
}

func nullable[T any](v T, ok bool, err error) (any, error) {
	if err != nil {
		return nil, err
	}
	if !ok {
		return nil, nil
	}
	return v, nil
}

func TestVectors(t *testing.T) {
	if len(fns) != 8 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	t.Logf("%d 件を照合", n)
}
