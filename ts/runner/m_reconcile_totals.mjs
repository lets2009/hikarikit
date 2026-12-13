// reconcile_totals モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _reconcile_totals()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function reconcile_totals({ Totals }) {
  return {
    'reconcile_totals.total.block_hashes': ['table int string', 'table', (a, b, c) => Totals.blockHashes(a, b, c)],
    'reconcile_totals.total.column_hash': ['table int string', 'string', (a, b, c) => Totals.columnHash(a, b, c)],
    'reconcile_totals.total.column_hash_ordered': ['table int string', 'string', (a, b, c) => Totals.columnHashOrdered(a, b, c)],
    'reconcile_totals.total.column_sum': ['table int string', 'string', (a, b, c) => Totals.columnSum(a, b, c)],
    'reconcile_totals.total.compare_totals': ['table table', 'table', (a, b) => Totals.compareTotals(a, b)],
    'reconcile_totals.total.control_totals': ['table string string', 'table', (a, b, c) => Totals.controlTotals(a, b, c)],
    'reconcile_totals.total.group_totals': ['table int int string', 'table', (a, b, c, d) => Totals.groupTotals(a, b, c, d)],
    'reconcile_totals.total.row_hash': ['list:string string', 'string', (a, b) => Totals.rowHash(a, b)],
    'reconcile_totals.total.sha256_hex': ['string', 'string', (a) => Totals.sha256Hex(a)],
    'reconcile_totals.total.table_hash': ['table string', 'string', (a, b) => Totals.tableHash(a, b)],
    'reconcile_totals.total.table_hash_ordered': ['table string', 'string', (a, b) => Totals.tableHashOrdered(a, b)],
    'reconcile_totals.total.unmatched_rows': ['table table string', 'table', (a, b, c) => Totals.unmatchedRows(a, b, c)],
  };
}
