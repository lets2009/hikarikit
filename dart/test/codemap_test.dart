// codemap モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/codemap/runner_codemap.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = codemapFunctions();
    expect(fns.length, 12);
    final n = checkWire(['codemap_apply.tsv', 'codemap_check.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
