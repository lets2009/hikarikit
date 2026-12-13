// numtext モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/numtext/runner_numtext.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = numtextFunctions();
    expect(fns.length, 10);
    final n = checkWire(['numtext_parse.tsv', 'numtext_kanji.tsv', 'numtext_format.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
