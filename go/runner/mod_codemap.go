//go:build hikarikitrunner

package main

import (
	c "mileage-techno.com/hikarikit/codemap"
)

// コード変換表モジュール（codemap）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("codemap.map.apply", "string table string", "string", func(a args) (any, error) { return c.MapApply(a.s(0), a.t(1), a.s(2)) })
	addX("codemap.map.apply_all", "list:string table string", "list:string", func(a args) (any, error) {
		return c.MapApplyAll(a.sl(0), a.t(1), a.s(2))
	})
	addX("codemap.map.apply_column", "table int table string", "table", func(a args) (any, error) {
		return c.MapApplyColumn(a.t(0), a.i(1), a.t(2), a.s(3))
	})
	addX("codemap.map.check", "table string", "table", func(a args) (any, error) { return c.MapCheck(a.t(0), a.s(1)) })
	addX("codemap.map.compose", "table table string", "table", func(a args) (any, error) { return c.MapCompose(a.t(0), a.t(1), a.s(2)) })
	addX("codemap.map.find_cycles", "table string", "table", func(a args) (any, error) { return c.MapFindCycles(a.t(0), a.s(1)) })
	addX("codemap.map.invert", "table string", "table", func(a args) (any, error) { return c.MapInvert(a.t(0), a.s(1)) })
	addX("codemap.map.many_to_one", "table string", "table", func(a args) (any, error) { return c.MapManyToOne(a.t(0), a.s(1)) })
	addX("codemap.map.normalize_key", "string int", "string", func(a args) (any, error) { return c.NormalizeKey(a.s(0), a.i(1)) })
	addX("codemap.map.one_to_many", "table string", "table", func(a args) (any, error) { return c.MapOneToMany(a.t(0), a.s(1)) })
	addX("codemap.map.unmapped", "list:string table string", "list:string", func(a args) (any, error) {
		return c.MapUnmapped(a.sl(0), a.t(1), a.s(2))
	})
	addX("codemap.map.unused", "list:string table string", "list:string", func(a args) (any, error) {
		return c.MapUnused(a.sl(0), a.t(1), a.s(2))
	})
}
