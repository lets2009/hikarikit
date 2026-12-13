// 拡充の新しいモジュールの正解表（docs/runner-protocol.md「拡充の新しいモジュールの正解表の形」）を、関数の表で全件照合する共通部品。
//
// 見出しは fn・a〜h（引数の数だけ）・expected。値は実行役の書き方のまま。実行役（runner/runner.dart）と同じ読み方で引数を読み、
// 答えを実行役の書き方にして比べる（実行役の [handle] をそのまま使うので、読み方・書き方は実行役と同じ）。
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../runner/runner.dart' show RunnerFn, handle;
import 'vectors.dart' show vectorsDir;

class WireRow {
  final String fn;
  final List<String> args;
  final String expected;
  WireRow(this.fn, this.args, this.expected);
}

/// 正解表 [name] の行（`fn` 列と a〜h の列、`expected`）
List<WireRow> wireRows(String name) {
  final text = File('${vectorsDir()}/$name').readAsStringSync(encoding: utf8);
  final out = <WireRow>[];
  List<String>? header;
  for (var line in text.split('\n')) {
    if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
    if (line.startsWith('#') || (line.isEmpty && header != null)) continue;
    final cols = line.split('\t');
    if (header == null) {
      header = cols;
      continue;
    }
    String col(String h) {
      final i = header!.indexOf(h);
      return i >= 0 && i < cols.length ? cols[i] : '';
    }

    final args = <String>[
      for (final c in 'abcdefgh'.split(''))
        if (header.contains(c)) col(c)
    ];
    out.add(WireRow(col('fn'), args, col('expected')));
  }
  return out;
}

/// [fns] の関数を、正解表 [tables] の行で全件照合する。どの関数にも [minimum] 行以上あること、正解表に [fns] に無い関数の行が無いこと、
/// 不一致が無いことを確かめる。照合した行の数を返す。
int checkWire(List<String> tables, Map<String, RunnerFn> fns, {int minimum = 1}) {
  final rows = <WireRow>[];
  for (final t in tables) {
    rows.addAll(wireRows(t));
  }
  final byFn = <String, List<WireRow>>{};
  for (final r in rows) {
    byFn.putIfAbsent(r.fn, () => []).add(r);
  }
  expect(byFn.keys.where((k) => !fns.containsKey(k)).toList()..sort(), isEmpty, reason: '正解表にあるのに照合していない関数');
  var count = 0;
  for (final fid in (fns.keys.toList()..sort())) {
    final rs = byFn[fid] ?? const <WireRow>[];
    expect(rs.length >= minimum, isTrue, reason: '正解表に行がありません: $fid');
    final n = fns[fid]!.$1.isEmpty ? 0 : fns[fid]!.$1.split(' ').length;
    final ng = <String>[];
    for (final r in rs) {
      final args = r.args.length >= n ? r.args.sublist(0, n) : [...r.args, for (var i = r.args.length; i < n; i++) ''];
      final line = [fid, ...args].join('\t');
      final got = _outcome(handle(line, fns));
      if (got != r.expected) ng.add('$fid ${args}\n  期待=[${r.expected}]\n  結果=[$got]');
    }
    expect(ng.take(10).toList(), isEmpty, reason: '$fid: ${ng.length} 件の不一致（${rs.length} 件中）');
    count += rs.length;
  }
  return count;
}

/// 実行役の 1 行の応答 → 正解表の答えの書き方（`OK<TAB>値` は値、`ERR<TAB>!エラー<TAB>メッセージ` は !エラー）
String _outcome(String? resp) {
  if (resp == null) return '!QUIT';
  final f = resp.split('\t');
  if (f[0] == 'OK') return f.length > 1 ? f.sublist(1).join('\t') : '';
  return f[1];
}
