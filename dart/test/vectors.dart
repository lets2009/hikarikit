import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

/// 正解表のフォルダ（環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors）
String vectorsDir() => Platform.environment['HIKARIKIT_VECTORS'] ?? '../tests/vectors';

List<String> _lines(String name) {
  final text = File('${vectorsDir()}/$name').readAsStringSync(encoding: utf8);
  return const LineSplitter().convert(text);
}

/// CSV（カンマ区切り）。見出し・コメント・空行を除く。末尾の空の列も残す
List<List<String>> readCsv(String name) {
  final rows = <List<String>>[];
  var header = true;
  for (final line in _lines(name)) {
    if (line.isEmpty || line.startsWith('#')) continue;
    if (header) {
      header = false;
      continue;
    }
    rows.add(line.split(','));
  }
  return rows;
}

/// TSV（タブ区切り）。見出し・コメントを除く
List<List<String>> readTsv(String name) {
  final rows = <List<String>>[];
  var header = true;
  for (final line in _lines(name)) {
    if (line.startsWith('#')) continue;
    if (header) {
      header = false;
      continue;
    }
    rows.add(line.split('\t'));
  }
  return rows;
}

/// 失敗した行を集めて、最後にまとめて報告する
class Failures {
  final List<String> list = [];

  void check(String expect, String got, String label) {
    if (expect != got) list.add('$label\n  期待=[$expect]\n  結果=[$got]');
  }

  /// 失敗があれば全件（多いときは先頭 30 件）を付けて落とす
  void verify() {
    if (list.isNotEmpty) {
      fail('${list.length} 件の不一致\n${list.take(30).join('\n')}');
    }
  }
}
