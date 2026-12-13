package ratio

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_ratio.go と同じ形。
var tables = []string{"ratio_rate.tsv", "ratio_series.tsv"}

var fns = map[string]vectors.WFn{
	"ratio.rate.percent":            {Types: "string string enum int enum", Ret: "string", Call: func(a A) (any, error) { return nullable(Percent(a.S(0), a.S(1), a.I(2), a.I(3), a.I(4))) }},
	"ratio.rate.share":              {Types: "list:string int enum", Ret: "list:string", Call: func(a A) (any, error) { return nullable(Share(a.SL(0), a.I(1), a.I(2))) }},
	"ratio.rate.share_fit":          {Types: "list:string int", Ret: "list:string", Call: func(a A) (any, error) { return nullable(ShareFit(a.SL(0), a.I(1))) }},
	"ratio.rate.growth":             {Types: "string string int enum", Ret: "string", Call: func(a A) (any, error) { return nullable(Growth(a.S(0), a.S(1), a.I(2), a.I(3))) }},
	"ratio.rate.achievement":        {Types: "string string string int enum", Ret: "string", Call: func(a A) (any, error) { return nullable(Achievement(a.S(0), a.S(1), a.S(2), a.I(3), a.I(4))) }},
	"ratio.rate.contribution":       {Types: "list:string list:string enum int enum", Ret: "list:string", Call: func(a A) (any, error) { return nullable(Contribution(a.SL(0), a.SL(1), a.I(2), a.I(3), a.I(4))) }},
	"ratio.rate.series_change":      {Types: "table int int enum", Ret: "table", Call: func(a A) (any, error) { return SeriesChange(a.T(0), a.I(1), a.I(2), a.I(3)) }},
	"ratio.series.moving_average":   {Types: "list:string int int int enum", Ret: "list:string", Call: func(a A) (any, error) { return MovingAverage(a.SL(0), a.I(1), a.I(2), a.I(3), a.I(4)) }},
	"ratio.series.cumulative":       {Types: "list:string", Ret: "list:string", Call: func(a A) (any, error) { return Cumulative(a.SL(0)) }},
	"ratio.series.cumulative_share": {Types: "list:string int enum", Ret: "list:string", Call: func(a A) (any, error) { return nullable(CumulativeShare(a.SL(0), a.I(1), a.I(2))) }},
	"ratio.series.index":            {Types: "list:string int int enum", Ret: "list:string", Call: func(a A) (any, error) { return nullable(Index(a.SL(0), a.I(1), a.I(2), a.I(3))) }},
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
	if len(fns) != 11 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	t.Logf("%d 件を照合", n)
}
