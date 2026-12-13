// 固定長モジュールのテスト（全言語共通の正解表 fixed_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/fixed/fixed.dart';
import 'package:hikarikit/src/fixed/runner_fixed.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = fixedFunctions();
    expect(fns.length, 11);
    final n = checkWire(['fixed_width.tsv', 'fixed_pad.tsv', 'fixed_record.tsv'], fns);
    expect(n > 100, isTrue);
  });

  test('代表例', () {
    expect(FixedWidth.byteLength('ｱｲｳ全角', 0), 3 + 4);
    expect(FixedPad.zeroPad(42, 5, 0), '00042');
  });
}
