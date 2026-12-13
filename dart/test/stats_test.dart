// stats モジュールのテスト（全言語共通の正解表 stats_*.tsv を、全関数・全件で照合）。
import 'package:hikarikit/src/stats/runner_stats.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = statsFunctions();
    expect(fns.length, 17);
    final n = checkWire(['stats_basic.tsv', 'stats_dispersion.tsv', 'stats_quantile.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
