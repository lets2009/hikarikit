package tree

import (
	"testing"

	"mileage-techno.com/hikarikit/internal/vectors"
)

type A = vectors.Args

// 正解表（tests/vectors）の全件照合。関数の表は go/runner/mod_tree.go と同じ形。
var tables = []string{"tree_diag.tsv", "tree_order.tsv", "tree_query.tsv"}

var fns = map[string]vectors.WFn{
	"tree.tree.check":                  {Types: "table", Ret: "table", Call: func(a A) (any, error) { return Check(a.T(0)) }},
	"tree.tree.has_cycle":              {Types: "table", Ret: "bool", Call: func(a A) (any, error) { return HasCycle(a.T(0)) }},
	"tree.tree.cycle_members":          {Types: "table", Ret: "list:string", Call: func(a A) (any, error) { return CycleMembers(a.T(0)) }},
	"tree.tree.roots":                  {Types: "table", Ret: "list:string", Call: func(a A) (any, error) { return Roots(a.T(0)) }},
	"tree.tree.orphans":                {Types: "table", Ret: "list:string", Call: func(a A) (any, error) { return Orphans(a.T(0)) }},
	"tree.tree.children":               {Types: "table string", Ret: "list:string", Call: func(a A) (any, error) { return Children(a.T(0), a.S(1)) }},
	"tree.tree.descendants":            {Types: "table string bool", Ret: "list:string", Call: func(a A) (any, error) { return Descendants(a.T(0), a.S(1), a.B(2)) }},
	"tree.tree.ancestors":              {Types: "table string", Ret: "list:string", Call: func(a A) (any, error) { return Ancestors(a.T(0), a.S(1)) }},
	"tree.tree.path":                   {Types: "table string string", Ret: "string", Call: func(a A) (any, error) { return Path(a.T(0), a.S(1), a.S(2)) }},
	"tree.tree.depth":                  {Types: "table string enum", Ret: "int", Call: func(a A) (any, error) { return Depth(a.T(0), a.S(1), a.I(2)) }},
	"tree.tree.is_leaf":                {Types: "table string", Ret: "bool", Call: func(a A) (any, error) { return IsLeaf(a.T(0), a.S(1)) }},
	"tree.tree.leaves":                 {Types: "table", Ret: "list:string", Call: func(a A) (any, error) { return Leaves(a.T(0)) }},
	"tree.tree.subtree_size":           {Types: "table string", Ret: "int", Call: func(a A) (any, error) { return SubtreeSize(a.T(0), a.S(1)) }},
	"tree.tree.is_descendant":          {Types: "table string string", Ret: "bool", Call: func(a A) (any, error) { return IsDescendant(a.T(0), a.S(1), a.S(2)) }},
	"tree.tree.lowest_common_ancestor": {Types: "table string string", Ret: "string", Call: func(a A) (any, error) { return nullable(LowestCommonAncestor(a.T(0), a.S(1), a.S(2))) }},
	"tree.tree.would_cycle":            {Types: "table string string", Ret: "bool", Call: func(a A) (any, error) { return WouldCycle(a.T(0), a.S(1), a.S(2)) }},
	"tree.tree.dfs_order":              {Types: "table enum", Ret: "table", Call: func(a A) (any, error) { return DfsOrder(a.T(0), a.I(1)) }},
	"tree.tree.rollup":                 {Types: "table enum", Ret: "table", Call: func(a A) (any, error) { return Rollup(a.T(0), a.I(1)) }},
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
	if len(fns) != 18 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	n := vectors.CheckWire(t, tables, fns, 1, nil)
	t.Logf("%d 件を照合", n)
}
