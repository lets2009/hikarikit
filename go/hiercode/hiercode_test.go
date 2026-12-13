package hiercode

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_hiercode.go と同じ形。
var tables = []string{"hiercode_basic.tsv", "hiercode_convert.tsv"}

var fns = map[string]vectors.WFn{
	"hiercode.code.validate":     {Types: "string string", Ret: "bool", Call: func(a A) (any, error) { return Validate(a.S(0), a.S(1)) }},
	"hiercode.code.level":        {Types: "string string", Ret: "int", Call: func(a A) (any, error) { return Level(a.S(0), a.S(1)) }},
	"hiercode.code.segments":     {Types: "string string", Ret: "list:string", Call: func(a A) (any, error) { return Segments(a.S(0), a.S(1)) }},
	"hiercode.code.join":         {Types: "list:string string", Ret: "string", Call: func(a A) (any, error) { return Join(a.SL(0), a.S(1)) }},
	"hiercode.code.parent":       {Types: "string string", Ret: "string", Call: func(a A) (any, error) { return nullable(Parent(a.S(0), a.S(1))) }},
	"hiercode.code.ancestors":    {Types: "string string", Ret: "list:string", Call: func(a A) (any, error) { return Ancestors(a.S(0), a.S(1)) }},
	"hiercode.code.is_ancestor":  {Types: "string string string", Ret: "bool", Call: func(a A) (any, error) { return IsAncestor(a.S(0), a.S(1), a.S(2)) }},
	"hiercode.code.sort":         {Types: "list:string string", Ret: "list:string", Call: func(a A) (any, error) { return Sort(a.SL(0), a.S(1)) }},
	"hiercode.code.to_table":     {Types: "list:string string", Ret: "table", Call: func(a A) (any, error) { return ToTable(a.SL(0), a.S(1)) }},
	"hiercode.code.from_table":   {Types: "table string", Ret: "table", Call: func(a A) (any, error) { return FromTable(a.T(0), a.S(1)) }},
	"hiercode.code.next_sibling": {Types: "list:string string string enum", Ret: "string", Call: func(a A) (any, error) { return NextSibling(a.SL(0), a.S(1), a.S(2), a.I(3)) }},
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
