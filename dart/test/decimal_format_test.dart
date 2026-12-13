// decimal_format モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/decimal_format/runner_decimal_format.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = decimalFormatFunctions();
    expect(fns.length, 9);
    final n = checkWire(['decimal_format_binary.tsv', 'decimal_format_packed.tsv', 'decimal_format_zoned.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
