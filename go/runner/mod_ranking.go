//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/ranking"
)

// ranking モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("ranking.rank.rank", "list:string enum enum", "list:string", func(a args) (any, error) { return ranking.Rank(a.sl(0), a.i(1), a.i(2)) })
	addX("ranking.rank.rank_table", "table enum enum", "table", func(a args) (any, error) { return ranking.RankTable(a.t(0), a.i(1), a.i(2)) })
	addX("ranking.rank.top_n", "table int enum bool", "table", func(a args) (any, error) { return ranking.TopN(a.t(0), a.i(1), a.i(2), a.b(3)) })
	addX("ranking.rank.percent_rank", "list:string string int enum", "string", func(a args) (any, error) { return nullable(ranking.PercentRank(a.sl(0), a.s(1), a.i(2), a.i(3))) })
	addX("ranking.rank.deviation_score", "list:string int enum", "list:string", func(a args) (any, error) { return ranking.DeviationScore(a.sl(0), a.i(1), a.i(2)) })
	addX("ranking.abc.classify", "table string", "table", func(a args) (any, error) { return ranking.AbcClassify(a.t(0), a.s(1)) })
	addX("ranking.abc.summary", "table int enum", "table", func(a args) (any, error) { return nullable(ranking.AbcSummary(a.t(0), a.i(1), a.i(2))) })
	addX("ranking.abc.pareto_count", "list:string string", "int", func(a args) (any, error) { return nullable(ranking.AbcParetoCount(a.sl(0), a.s(1))) })
}
