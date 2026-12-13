//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/report"
)

// report モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("report.break.insert_totals", "table string", "table", func(a args) (any, error) { return report.InsertTotals(a.t(0), a.s(1)) })
	addX("report.break.break_levels", "table string", "list:int", func(a args) (any, error) { return report.BreakLevels(a.t(0), a.s(1)) })
	addX("report.break.running_total", "table string", "list:string", func(a args) (any, error) { return report.RunningTotal(a.t(0), a.s(1)) })
	addX("report.page.breaks", "list:string int string", "list:int", func(a args) (any, error) { return report.PageBreaks(a.sl(0), a.i(1), a.s(2)) })
	addX("report.page.numbers", "list:string int string", "list:int", func(a args) (any, error) { return report.PageNumbers(a.sl(0), a.i(1), a.s(2)) })
	addX("report.page.carry", "list:string list:int", "table", func(a args) (any, error) { return report.PageCarry(a.sl(0), a.ll(1)) })
	addX("report.format.blank_repeats", "table string", "table", func(a args) (any, error) { return report.BlankRepeats(a.t(0), a.s(1)) })
	addX("report.format.display_width", "string", "int", func(a args) (any, error) { return report.DisplayWidth(a.s(0)) })
	addX("report.format.fit", "string int enum enum", "string", func(a args) (any, error) { return report.Fit(a.s(0), a.i(1), a.i(2), a.i(3)) })
	addX("report.format.amount", "string int enum bool bool", "string", func(a args) (any, error) { return report.Amount(a.s(0), a.i(1), a.i(2), a.b(3), a.b(4)) })
}
