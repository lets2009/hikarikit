// validate モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/validate/runner_validate.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = validateFunctions();
    expect(fns.length, 19);
    final n = checkWire(['validate_rule.tsv', 'validate_table.tsv', 'validate_value.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
