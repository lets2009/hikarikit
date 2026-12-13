// ranking モジュールのテスト（全言語共通の正解表 ranking_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/ranking/runner_ranking.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = rankingFunctions();
    expect(fns.length, 8);
    final n = checkWire(['ranking_abc.tsv', 'ranking_rank.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
