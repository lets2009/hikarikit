// allocate モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/allocate/runner_allocate.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = allocateFunctions();
    expect(fns.length, 13);
    final n = checkWire(['allocate_split.tsv', 'allocate_price.tsv', 'allocate_average.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
