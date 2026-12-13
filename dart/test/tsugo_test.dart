import 'package:test/test.dart';
import 'package:hikarikit/hikarikit.dart';

import 'vectors.dart';

/// 実行役の table の書き方（行 ; 列 |、セルの中は \; \| \\）を表にする
List<List<String>> parseTable(String s) {
  if (s.isEmpty) return [];
  final rows = <List<String>>[];
  var row = <String>[];
  final cur = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (c == '\\' && i + 1 < s.length && ';|\\'.contains(s[i + 1])) {
      cur.write(s[i + 1]);
      i++;
    } else if (c == '|') {
      row.add(cur.toString());
      cur.clear();
    } else if (c == ';') {
      row.add(cur.toString());
      rows.add(row);
      row = <String>[];
      cur.clear();
    } else {
      cur.write(c);
    }
  }
  row.add(cur.toString());
  rows.add(row);
  return rows;
}

/// 成功なら結果、HikariKitTsugoException なら "!INVALID"
String run(String Function() f) {
  try {
    return f();
  } on HikariKitTsugoException {
    return '!INVALID';
  }
}

void main() {
  test('突き合わせ', () {
    final f = Failures();
    final rows = readTsv('tsugo_reconcile.tsv');
    expect(rows.length, greaterThan(50));
    for (final r in rows) {
      final got = run(() => Match.reconcile(parseTable(r[0]), parseTable(r[1]), r[2])
          .map((x) => x.toList().join('|'))
          .join(';'));
      f.check(r[3], got, 'spec=${r[2]}');
    }
    f.verify();
  });

  test('数える', () {
    final f = Failures();
    final rows = readTsv('tsugo_summary.tsv');
    expect(rows, isNotEmpty);
    for (final r in rows) {
      final got = run(() => Match.summary([for (final x in parseTable(r[0])) MatchRow(x[0], 0, 0, '')]));
      f.check(r[1], got, '[${r[0]}]');
    }
    f.verify();
  });

  test('合算の組み合わせ', () {
    final f = Failures();
    final rows = readTsv('tsugo_find.tsv');
    expect(rows, isNotEmpty);
    for (final r in rows) {
      final got = run(() {
        final amounts = r[0].isEmpty ? <int>[] : r[0].split('|').map(int.parse).toList();
        return Combination.find(amounts, int.parse(r[1]), r[2]).join('|');
      });
      f.check(r[3], got, '[${r[0]}] target=${r[1]} spec=${r[2]}');
    }
    f.verify();
  });
}
