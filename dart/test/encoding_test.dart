// 文字コードモジュールのテスト（全言語共通の正解表 encoding_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/encoding/encoding_api.dart';
import 'package:hikarikit/src/encoding/runner_encoding.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = encodingFunctions();
    expect(fns.length, 18);
    final n = checkWire(['encoding_utf.tsv', 'encoding_cp932.tsv', 'encoding_ebcdic.tsv', 'encoding_custom.tsv'], fns);
    expect(n > 500, isTrue);
  });

  test('代表例', () {
    expect(EncodingCp932.encode('髙①', 0), [0xFB, 0xFC, 0x87, 0x40]);
    expect(EncodingUtf8.decode([0xE3, 0x81, 0x82]), 'あ');
  });
}
