// 実行役（runner/runner.dart）が呼ぶ「移行の照合」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'totals.dart';

Map<String, RunnerFn> reconcileTotalsFunctions() => {
      'reconcile_totals.total.block_hashes':
          rf('table int string', 'table', (a) => ReconcileTotals.blockHashes(at(a[0]), ai(a[1]), as_(a[2]))),
      'reconcile_totals.total.column_hash':
          rf('table int string', 'string', (a) => ReconcileTotals.columnHash(at(a[0]), ai(a[1]), as_(a[2]))),
      'reconcile_totals.total.column_hash_ordered':
          rf('table int string', 'string', (a) => ReconcileTotals.columnHashOrdered(at(a[0]), ai(a[1]), as_(a[2]))),
      'reconcile_totals.total.column_sum':
          rf('table int string', 'string', (a) => ReconcileTotals.columnSum(at(a[0]), ai(a[1]), as_(a[2]))),
      'reconcile_totals.total.compare_totals':
          rf('table table', 'table', (a) => ReconcileTotals.compareTotals(at(a[0]), at(a[1]))),
      'reconcile_totals.total.control_totals':
          rf('table string string', 'table', (a) => ReconcileTotals.controlTotals(at(a[0]), as_(a[1]), as_(a[2]))),
      'reconcile_totals.total.group_totals': rf('table int int string', 'table',
          (a) => ReconcileTotals.groupTotals(at(a[0]), ai(a[1]), ai(a[2]), as_(a[3]))),
      'reconcile_totals.total.row_hash': rf('list:string string', 'string', (a) => ReconcileTotals.rowHash(aS(a[0]), as_(a[1]))),
      'reconcile_totals.total.sha256_hex': rf('string', 'string', (a) => ReconcileTotals.sha256Hex(as_(a[0]))),
      'reconcile_totals.total.table_hash': rf('table string', 'string', (a) => ReconcileTotals.tableHash(at(a[0]), as_(a[1]))),
      'reconcile_totals.total.table_hash_ordered':
          rf('table string', 'string', (a) => ReconcileTotals.tableHashOrdered(at(a[0]), as_(a[1]))),
      'reconcile_totals.total.unmatched_rows':
          rf('table table string', 'table', (a) => ReconcileTotals.unmatchedRows(at(a[0]), at(a[1]), as_(a[2]))),
    };
