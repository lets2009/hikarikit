// reconcile_totals モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/reconcile_totals/runner_reconcile_totals.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = reconcileTotalsFunctions();
    expect(fns.length, 12);
    final n = checkWire(['reconcile_totals_hash.tsv', 'reconcile_totals_totals.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
