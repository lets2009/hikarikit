//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/aggregate"
)

// aggregate モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("aggregate.period.period_of", "string enum string", "string", func(a args) (any, error) { return aggregate.PeriodOf(a.s(0), a.i(1), a.s(2)) })
	addX("aggregate.period.list_periods", "string string enum string", "list:string", func(a args) (any, error) { return aggregate.ListPeriods(a.s(0), a.s(1), a.i(2), a.s(3)) })
	addX("aggregate.period.by_period", "table enum string", "table", func(a args) (any, error) { return aggregate.ByPeriod(a.t(0), a.i(1), a.s(2)) })
	addX("aggregate.age.age_band", "int int int", "string", func(a args) (any, error) { return aggregate.AgeBand(a.i(0), a.i(1), a.i(2)) })
	addX("aggregate.age.by_age_band", "list:string string int int", "table", func(a args) (any, error) { return aggregate.ByAgeBand(a.sl(0), a.s(1), a.i(2), a.i(3)) })
	addX("aggregate.histogram.bins", "list:string string", "table", func(a args) (any, error) { return aggregate.Bins(a.sl(0), a.s(1)) })
	addX("aggregate.histogram.class_of", "string string string int", "list:string", func(a args) (any, error) { return aggregate.ClassOf(a.s(0), a.s(1), a.s(2), a.i(3)) })
	addX("aggregate.cross.crosstab", "table string", "table", func(a args) (any, error) { return aggregate.Crosstab(a.t(0), a.s(1)) })
	addX("aggregate.group.group_by", "table string", "table", func(a args) (any, error) { return aggregate.GroupBy(a.t(0), a.s(1)) })
}
