// hiercode モジュールのテスト（全言語共通の正解表 hiercode_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/hiercode/runner_hiercode.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = hiercodeFunctions();
    expect(fns.length, 11);
    final n = checkWire(['hiercode_basic.tsv', 'hiercode_convert.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
