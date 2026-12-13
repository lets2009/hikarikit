// delta モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/delta/runner_delta.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = deltaFunctions();
    expect(fns.length, 7);
    final n = checkWire(['delta_diff.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
