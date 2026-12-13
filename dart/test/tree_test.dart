// tree モジュールのテスト（全言語共通の正解表 tree_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/tree/runner_tree.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = treeFunctions();
    expect(fns.length, 18);
    final n = checkWire(['tree_diag.tsv', 'tree_order.tsv', 'tree_query.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
