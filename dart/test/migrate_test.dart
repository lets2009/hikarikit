// migrate モジュールのテスト（全言語共通の正解表 を、全関数・全件で照合）。
import 'package:hikarikit/src/migrate/runner_migrate.dart';
import 'package:test/test.dart';

import 'wire_vectors.dart';

void main() {
  test('全関数の正解表', () {
    final fns = migrateFunctions();
    expect(fns.length, 18);
    final n = checkWire(['migrate_blank_bool.tsv', 'migrate_convert_table.tsv', 'migrate_convert_value.tsv', 'migrate_number.tsv', 'migrate_text.tsv'], fns);
    expect(n > 50, isTrue);
  });
}
