import 'package:test/test.dart';
import 'package:hikarikit/hikarikit.dart';

import 'vectors.dart';

/// 表の書き方（行 ; 列 |、セルの中は \; \| \\）を表にする。空文字は空の表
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

/// 1 件（| 区切りの list）
List<String> parseList(String s) => s.isEmpty ? [] : parseTable(s)[0];

/// 成功なら結果、HikariKitDoitsuException なら "!INVALID"
String run(String Function() f) {
  try {
    return f();
  } on HikariKitDoitsuException {
    return '!INVALID';
  }
}

void main() {
  test('2 件の点数', () {
    final f = Failures();
    final rows = readTsv('doitsu_score_pair.tsv');
    expect(rows.length, greaterThan(100));
    for (final r in rows) {
      final got = run(() => Score.pair(parseList(r[0]), parseList(r[1]), r[2]).toString());
      f.check(r[3], got, 'spec=${r[2]}');
    }
    f.verify();
  });

  test('束ね', () {
    final f = Failures();
    final rows = readTsv('doitsu_cluster_group.tsv');
    expect(rows.length, greaterThan(50));
    for (final r in rows) {
      final got = run(() => Cluster.group(parseTable(r[0]), r[1]).map((x) => x.toList().join('|')).join(';'));
      f.check(r[2], got, 'spec=${r[1]}');
    }
    f.verify();
  });

  test('組の一覧', () {
    final f = Failures();
    final rows = readTsv('doitsu_cluster_pairs.tsv');
    expect(rows.length, greaterThan(50));
    for (final r in rows) {
      final got = run(() => Cluster.pairs(parseTable(r[0]), r[1]).map((x) => x.toList().join('|')).join(';'));
      f.check(r[2], got, 'spec=${r[1]}');
    }
    f.verify();
  });
}
