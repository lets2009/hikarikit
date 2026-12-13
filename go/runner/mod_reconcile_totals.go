//go:build hikarikitrunner

package main

import (
	rt "mileage-techno.com/hikarikit/reconcile_totals"
)

// 移行の照合モジュール（reconcile_totals）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("reconcile_totals.total.block_hashes", "table int string", "table", func(a args) (any, error) {
		return rt.TotalBlockHashes(a.t(0), a.i(1), a.s(2))
	})
	addX("reconcile_totals.total.column_hash", "table int string", "string", func(a args) (any, error) {
		return rt.TotalColumnHash(a.t(0), a.i(1), a.s(2))
	})
	addX("reconcile_totals.total.column_hash_ordered", "table int string", "string", func(a args) (any, error) {
		return rt.TotalColumnHashOrdered(a.t(0), a.i(1), a.s(2))
	})
	addX("reconcile_totals.total.column_sum", "table int string", "string", func(a args) (any, error) {
		return rt.TotalColumnSum(a.t(0), a.i(1), a.s(2))
	})
	addX("reconcile_totals.total.compare_totals", "table table", "table", func(a args) (any, error) {
		return rt.TotalCompareTotals(a.t(0), a.t(1))
	})
	addX("reconcile_totals.total.control_totals", "table string string", "table", func(a args) (any, error) {
		return rt.TotalControlTotals(a.t(0), a.s(1), a.s(2))
	})
	addX("reconcile_totals.total.group_totals", "table int int string", "table", func(a args) (any, error) {
		return rt.TotalGroupTotals(a.t(0), a.i(1), a.i(2), a.s(3))
	})
	addX("reconcile_totals.total.row_hash", "list:string string", "string", func(a args) (any, error) {
		return rt.TotalRowHash(a.sl(0), a.s(1))
	})
	addX("reconcile_totals.total.sha256_hex", "string", "string", func(a args) (any, error) { return rt.TotalSha256Hex(a.s(0)) })
	addX("reconcile_totals.total.table_hash", "table string", "string", func(a args) (any, error) {
		return rt.TotalTableHash(a.t(0), a.s(1))
	})
	addX("reconcile_totals.total.table_hash_ordered", "table string", "string", func(a args) (any, error) {
		return rt.TotalTableHashOrdered(a.t(0), a.s(1))
	})
	addX("reconcile_totals.total.unmatched_rows", "table table string", "table", func(a args) (any, error) {
		return rt.TotalUnmatchedRows(a.t(0), a.t(1), a.s(2))
	})
}
