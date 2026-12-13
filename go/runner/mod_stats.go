//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/stats"
)

// 統計モジュール（stats）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("stats.basic.count", "list:string", "int", func(a args) (any, error) { return stats.Count(a.sl(0)) })
	addX("stats.basic.sum", "list:string", "string", func(a args) (any, error) { return stats.Sum(a.sl(0)) })
	addX("stats.basic.min", "list:string", "string", func(a args) (any, error) { return nullable(stats.Min(a.sl(0))) })
	addX("stats.basic.max", "list:string", "string", func(a args) (any, error) { return nullable(stats.Max(a.sl(0))) })
	addX("stats.basic.range", "list:string", "string", func(a args) (any, error) { return nullable(stats.Range(a.sl(0))) })
	addX("stats.basic.mean", "list:string int enum", "string", func(a args) (any, error) {
		return nullable(stats.Mean(a.sl(0), a.i(1), a.i(2)))
	})
	addX("stats.basic.median", "list:string int enum", "string", func(a args) (any, error) {
		return nullable(stats.Median(a.sl(0), a.i(1), a.i(2)))
	})
	addX("stats.basic.mode", "list:string enum", "string", func(a args) (any, error) {
		return nullable(stats.Mode(a.sl(0), a.i(1)))
	})
	addX("stats.basic.modes", "list:string", "list:string", func(a args) (any, error) { return nullable(stats.Modes(a.sl(0))) })
	addX("stats.basic.quantile", "list:string string enum int enum", "string", func(a args) (any, error) {
		return nullable(stats.Quantile(a.sl(0), a.s(1), a.i(2), a.i(3), a.i(4)))
	})
	addX("stats.basic.iqr", "list:string enum int enum", "string", func(a args) (any, error) {
		return nullable(stats.IQR(a.sl(0), a.i(1), a.i(2), a.i(3)))
	})
	addX("stats.basic.variance", "list:string enum int enum", "string", func(a args) (any, error) {
		return nullable(stats.Variance(a.sl(0), a.i(1), a.i(2), a.i(3)))
	})
	addX("stats.basic.stddev", "list:string enum int enum", "string", func(a args) (any, error) {
		return nullable(stats.Stddev(a.sl(0), a.i(1), a.i(2), a.i(3)))
	})
	addX("stats.basic.covariance", "list:string list:string enum int enum", "string", func(a args) (any, error) {
		return nullable(stats.Covariance(a.sl(0), a.sl(1), a.i(2), a.i(3), a.i(4)))
	})
	addX("stats.basic.weighted_mean", "list:string list:string int enum", "string", func(a args) (any, error) {
		return nullable(stats.WeightedMean(a.sl(0), a.sl(1), a.i(2), a.i(3)))
	})
	addX("stats.basic.sqrt", "string int enum", "string", func(a args) (any, error) { return stats.Sqrt(a.s(0), a.i(1), a.i(2)) })
	addX("stats.basic.round", "string int enum", "string", func(a args) (any, error) { return stats.Round(a.s(0), a.i(1), a.i(2)) })
}
