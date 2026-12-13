//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/tree"
)

// tree モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("tree.tree.check", "table", "table", func(a args) (any, error) { return tree.Check(a.t(0)) })
	addX("tree.tree.has_cycle", "table", "bool", func(a args) (any, error) { return tree.HasCycle(a.t(0)) })
	addX("tree.tree.cycle_members", "table", "list:string", func(a args) (any, error) { return tree.CycleMembers(a.t(0)) })
	addX("tree.tree.roots", "table", "list:string", func(a args) (any, error) { return tree.Roots(a.t(0)) })
	addX("tree.tree.orphans", "table", "list:string", func(a args) (any, error) { return tree.Orphans(a.t(0)) })
	addX("tree.tree.children", "table string", "list:string", func(a args) (any, error) { return tree.Children(a.t(0), a.s(1)) })
	addX("tree.tree.descendants", "table string bool", "list:string", func(a args) (any, error) { return tree.Descendants(a.t(0), a.s(1), a.b(2)) })
	addX("tree.tree.ancestors", "table string", "list:string", func(a args) (any, error) { return tree.Ancestors(a.t(0), a.s(1)) })
	addX("tree.tree.path", "table string string", "string", func(a args) (any, error) { return tree.Path(a.t(0), a.s(1), a.s(2)) })
	addX("tree.tree.depth", "table string enum", "int", func(a args) (any, error) { return tree.Depth(a.t(0), a.s(1), a.i(2)) })
	addX("tree.tree.is_leaf", "table string", "bool", func(a args) (any, error) { return tree.IsLeaf(a.t(0), a.s(1)) })
	addX("tree.tree.leaves", "table", "list:string", func(a args) (any, error) { return tree.Leaves(a.t(0)) })
	addX("tree.tree.subtree_size", "table string", "int", func(a args) (any, error) { return tree.SubtreeSize(a.t(0), a.s(1)) })
	addX("tree.tree.is_descendant", "table string string", "bool", func(a args) (any, error) { return tree.IsDescendant(a.t(0), a.s(1), a.s(2)) })
	addX("tree.tree.lowest_common_ancestor", "table string string", "string", func(a args) (any, error) { return nullable(tree.LowestCommonAncestor(a.t(0), a.s(1), a.s(2))) })
	addX("tree.tree.would_cycle", "table string string", "bool", func(a args) (any, error) { return tree.WouldCycle(a.t(0), a.s(1), a.s(2)) })
	addX("tree.tree.dfs_order", "table enum", "table", func(a args) (any, error) { return tree.DfsOrder(a.t(0), a.i(1)) })
	addX("tree.tree.rollup", "table enum", "table", func(a args) (any, error) { return tree.Rollup(a.t(0), a.i(1)) })
}
