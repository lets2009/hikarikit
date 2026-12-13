// ratio モジュールのテスト（全言語共通の正解表 ratio_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/ratio/runner_ratio.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = ratioFunctions();
    expect(fns.length, 11);
    final n = checkWire(['ratio_rate.tsv', 'ratio_series.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
