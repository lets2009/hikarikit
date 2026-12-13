//go:build hikarikitrunner

package main

import (
	d "mileage-techno.com/hikarikit/delta"
)

// 差分抽出モジュール（delta）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("delta.diff.added", "table table string", "table", func(a args) (any, error) { return d.DiffAdded(a.t(0), a.t(1), a.s(2)) })
	addX("delta.diff.changed_columns", "table table string", "table", func(a args) (any, error) {
		return d.DiffChangedColumns(a.t(0), a.t(1), a.s(2))
	})
	addX("delta.diff.changed_rows", "table table string", "table", func(a args) (any, error) {
		return d.DiffChangedRows(a.t(0), a.t(1), a.s(2))
	})
	addX("delta.diff.deleted", "table table string", "table", func(a args) (any, error) { return d.DiffDeleted(a.t(0), a.t(1), a.s(2)) })
	addX("delta.diff.diff", "table table string", "table", func(a args) (any, error) { return d.DiffDiff(a.t(0), a.t(1), a.s(2)) })
	addX("delta.diff.is_same", "table table string", "bool", func(a args) (any, error) { return d.DiffIsSame(a.t(0), a.t(1), a.s(2)) })
	addX("delta.diff.summary", "table table string", "list:int", func(a args) (any, error) { return d.DiffSummary(a.t(0), a.t(1), a.s(2)) })
}
