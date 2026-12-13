//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/ratio"
)

// ratio モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("ratio.rate.percent", "string string enum int enum", "string", func(a args) (any, error) { return nullable(ratio.Percent(a.s(0), a.s(1), a.i(2), a.i(3), a.i(4))) })
	addX("ratio.rate.share", "list:string int enum", "list:string", func(a args) (any, error) { return nullable(ratio.Share(a.sl(0), a.i(1), a.i(2))) })
	addX("ratio.rate.share_fit", "list:string int", "list:string", func(a args) (any, error) { return nullable(ratio.ShareFit(a.sl(0), a.i(1))) })
	addX("ratio.rate.growth", "string string int enum", "string", func(a args) (any, error) { return nullable(ratio.Growth(a.s(0), a.s(1), a.i(2), a.i(3))) })
	addX("ratio.rate.achievement", "string string string int enum", "string", func(a args) (any, error) { return nullable(ratio.Achievement(a.s(0), a.s(1), a.s(2), a.i(3), a.i(4))) })
	addX("ratio.rate.contribution", "list:string list:string enum int enum", "list:string", func(a args) (any, error) {
		return nullable(ratio.Contribution(a.sl(0), a.sl(1), a.i(2), a.i(3), a.i(4)))
	})
	addX("ratio.rate.series_change", "table int int enum", "table", func(a args) (any, error) { return ratio.SeriesChange(a.t(0), a.i(1), a.i(2), a.i(3)) })
	addX("ratio.series.moving_average", "list:string int int int enum", "list:string", func(a args) (any, error) { return ratio.MovingAverage(a.sl(0), a.i(1), a.i(2), a.i(3), a.i(4)) })
	addX("ratio.series.cumulative", "list:string", "list:string", func(a args) (any, error) { return ratio.Cumulative(a.sl(0)) })
	addX("ratio.series.cumulative_share", "list:string int enum", "list:string", func(a args) (any, error) { return nullable(ratio.CumulativeShare(a.sl(0), a.i(1), a.i(2))) })
	addX("ratio.series.index", "list:string int int enum", "list:string", func(a args) (any, error) { return nullable(ratio.Index(a.sl(0), a.i(1), a.i(2), a.i(3))) })
}
