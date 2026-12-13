//go:build hikarikitrunner

package main

import (
	"mileage-techno.com/hikarikit/hiercode"
)

// hiercode モジュールの関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("hiercode.code.validate", "string string", "bool", func(a args) (any, error) { return hiercode.Validate(a.s(0), a.s(1)) })
	addX("hiercode.code.level", "string string", "int", func(a args) (any, error) { return hiercode.Level(a.s(0), a.s(1)) })
	addX("hiercode.code.segments", "string string", "list:string", func(a args) (any, error) { return hiercode.Segments(a.s(0), a.s(1)) })
	addX("hiercode.code.join", "list:string string", "string", func(a args) (any, error) { return hiercode.Join(a.sl(0), a.s(1)) })
	addX("hiercode.code.parent", "string string", "string", func(a args) (any, error) { return nullable(hiercode.Parent(a.s(0), a.s(1))) })
	addX("hiercode.code.ancestors", "string string", "list:string", func(a args) (any, error) { return hiercode.Ancestors(a.s(0), a.s(1)) })
	addX("hiercode.code.is_ancestor", "string string string", "bool", func(a args) (any, error) { return hiercode.IsAncestor(a.s(0), a.s(1), a.s(2)) })
	addX("hiercode.code.sort", "list:string string", "list:string", func(a args) (any, error) { return hiercode.Sort(a.sl(0), a.s(1)) })
	addX("hiercode.code.to_table", "list:string string", "table", func(a args) (any, error) { return hiercode.ToTable(a.sl(0), a.s(1)) })
	addX("hiercode.code.from_table", "table string", "table", func(a args) (any, error) { return hiercode.FromTable(a.t(0), a.s(1)) })
	addX("hiercode.code.next_sibling", "list:string string string enum", "string", func(a args) (any, error) { return hiercode.NextSibling(a.sl(0), a.s(1), a.s(2), a.i(3)) })
}
