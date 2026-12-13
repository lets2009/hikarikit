package stats

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

func nullable[T any](v T, ok bool, err error) (any, error) {
	if err != nil {
		return nil, err
	}
	if !ok {
		return nil, nil
	}
	return v, nil
}

var tables = []string{"stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv"}

// 実行役（go/runner/mod_stats.go）の表と同じ形: id → (引数の型, 戻り値の型, 関数)。
var fns = map[string]vectors.WFn{
	"stats.basic.count": {Types: "list:string", Ret: "int", Call: func(a A) (any, error) { return Count(a.SL(0)) }},
	"stats.basic.sum":   {Types: "list:string", Ret: "string", Call: func(a A) (any, error) { return Sum(a.SL(0)) }},
	"stats.basic.min":   {Types: "list:string", Ret: "string", Call: func(a A) (any, error) { return nullable(Min(a.SL(0))) }},
	"stats.basic.max":   {Types: "list:string", Ret: "string", Call: func(a A) (any, error) { return nullable(Max(a.SL(0))) }},
	"stats.basic.range": {Types: "list:string", Ret: "string", Call: func(a A) (any, error) { return nullable(Range(a.SL(0))) }},
	"stats.basic.mean": {Types: "list:string int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Mean(a.SL(0), a.I(1), a.I(2)))
	}},
	"stats.basic.median": {Types: "list:string int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Median(a.SL(0), a.I(1), a.I(2)))
	}},
	"stats.basic.mode": {Types: "list:string enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Mode(a.SL(0), a.I(1)))
	}},
	"stats.basic.modes": {Types: "list:string", Ret: "list:string", Call: func(a A) (any, error) { return nullable(Modes(a.SL(0))) }},
	"stats.basic.quantile": {Types: "list:string string enum int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Quantile(a.SL(0), a.S(1), a.I(2), a.I(3), a.I(4)))
	}},
	"stats.basic.iqr": {Types: "list:string enum int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(IQR(a.SL(0), a.I(1), a.I(2), a.I(3)))
	}},
	"stats.basic.variance": {Types: "list:string enum int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Variance(a.SL(0), a.I(1), a.I(2), a.I(3)))
	}},
	"stats.basic.stddev": {Types: "list:string enum int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Stddev(a.SL(0), a.I(1), a.I(2), a.I(3)))
	}},
	"stats.basic.covariance": {Types: "list:string list:string enum int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(Covariance(a.SL(0), a.SL(1), a.I(2), a.I(3), a.I(4)))
	}},
	"stats.basic.weighted_mean": {Types: "list:string list:string int enum", Ret: "string", Call: func(a A) (any, error) {
		return nullable(WeightedMean(a.SL(0), a.SL(1), a.I(2), a.I(3)))
	}},
	"stats.basic.sqrt":  {Types: "string int enum", Ret: "string", Call: func(a A) (any, error) { return Sqrt(a.S(0), a.I(1), a.I(2)) }},
	"stats.basic.round": {Types: "string int enum", Ret: "string", Call: func(a A) (any, error) { return Round(a.S(0), a.I(1), a.I(2)) }},
}

func TestVectors(t *testing.T) {
	if len(fns) != 17 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	if n < 100 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
	t.Logf("%d 件を照合", n)
}

func TestAPI(t *testing.T) {
	got, _, err := Mean([]string{"2", "4", "4", "4", "5", "5", "7", "9"}, 2, 1)
	if err != nil || got != "5.00" {
		t.Fatalf("Mean: %q %v", got, err)
	}
	m := "999999999999999"
	vals := []string{}
	for i := 0; i < 9300; i++ {
		vals = append(vals, m)
	}
	for i := 0; i < 9300; i++ {
		vals = append(vals, "-"+m)
	}
	vals = append(vals, "7")
	if s, err := Sum(vals); err != nil || s != "7" { // 途中の和は 9.3×10^18
		t.Fatalf("Sum: %q %v", s, err)
	}
	if _, err := Sum(vals[:9300]); err == nil || err.Error() == "" { // 答えが入らない
		t.Fatalf("Sum は !RANGE になるはず: %v", err)
	}
	if v, ok, err := Min(nil); err != nil || ok || v != "" {
		t.Fatalf("Min(空): %q %v %v", v, ok, err)
	}
}
