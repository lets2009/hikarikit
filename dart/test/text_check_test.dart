// 文字の検査モジュールのテスト（全言語共通の正解表 text_check_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/text_check/runner_text_check.dart';
import 'package:hikarikit/src/text_check/text_check.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = textCheckFunctions();
    expect(fns.length, 22);
    final n = checkWire(['text_check_kind.tsv', 'text_check_clean.tsv'], fns);
    expect(n > 300, isTrue);
  });

  test('代表例', () {
    expect(TextCheckKind.isEmail('a@example.com', false), isTrue);
    expect(TextCheckClean.normalizeNewline('a\r\nb', 1), 'a\nb');
    expect(TextCheckKind.findNonbmp('a𠮷'), 1);
  });
}
