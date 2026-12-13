package report

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_report.go と同じ形。
var tables = []string{"report_break.tsv", "report_format.tsv", "report_page.tsv"}

var fns = map[string]vectors.WFn{
	"report.break.insert_totals":  {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return InsertTotals(a.T(0), a.S(1)) }},
	"report.break.break_levels":   {Types: "table string", Ret: "list:int", Call: func(a A) (any, error) { return BreakLevels(a.T(0), a.S(1)) }},
	"report.break.running_total":  {Types: "table string", Ret: "list:string", Call: func(a A) (any, error) { return RunningTotal(a.T(0), a.S(1)) }},
	"report.page.breaks":          {Types: "list:string int string", Ret: "list:int", Call: func(a A) (any, error) { return PageBreaks(a.SL(0), a.I(1), a.S(2)) }},
	"report.page.numbers":         {Types: "list:string int string", Ret: "list:int", Call: func(a A) (any, error) { return PageNumbers(a.SL(0), a.I(1), a.S(2)) }},
	"report.page.carry":           {Types: "list:string list:int", Ret: "table", Call: func(a A) (any, error) { return PageCarry(a.SL(0), a.LL(1)) }},
	"report.format.blank_repeats": {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return BlankRepeats(a.T(0), a.S(1)) }},
	"report.format.display_width": {Types: "string", Ret: "int", Call: func(a A) (any, error) { return DisplayWidth(a.S(0)) }},
	"report.format.fit":           {Types: "string int enum enum", Ret: "string", Call: func(a A) (any, error) { return Fit(a.S(0), a.I(1), a.I(2), a.I(3)) }},
	"report.format.amount":        {Types: "string int enum bool bool", Ret: "string", Call: func(a A) (any, error) { return Amount(a.S(0), a.I(1), a.I(2), a.B(3), a.B(4)) }},
}

func TestVectors(t *testing.T) {
	if len(fns) != 10 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	t.Logf("%d 件を照合", n)
}

func TestRunningTotalEmptyAndRectZeroWidth(t *testing.T) {
	if _, err := RunningTotal([][]string{}, "keys=1;sum=2"); err == nil {
		t.Error("行が無ければ列番号が列数を超える")
	}
	if err := catchPanic(func() { rect([][]string{{}}) }); err == nil {
		t.Error("列数 0 の行は誤り")
	}
}

func catchPanic(f func()) (err error) {
	defer func() {
		if r := recover(); r != nil {
			err, _ = r.(error)
		}
	}()
	f()
	return nil
}
