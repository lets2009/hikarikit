// 移行の照合: 列・行・表のハッシュ（SHA-256 ベース）、合計（小数も正確に）、コントロールトータル、前後の突き合わせ（仕様は 説明書_データ移行モジュール.md）。
import 'dart:convert';
import 'dart:typed_data';

import '../bizcore/errors.dart';
import '../migrate/migrate_core.dart';
import 'sha256.dart';
import '../migrate/error_codes.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

List<int> _enc(String c) {
  final b = utf8.encode(c);
  return [...ascii.encode('${b.length}'), 0x3A, ...b];
}

/// 列のセル 1 つのダイジェスト（32 バイト）。
Uint8List _cellDigest(String c) => sha256([0x43, ..._enc(c)]);

Uint8List _rowDigest(List<String> cells) =>
    sha256([0x52, ...ascii.encode('${cells.length}'), 0x3B, for (final c in cells) ..._enc(c)]);

/// 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする。
String _setHash(Iterable<Uint8List> digests) {
  var t = BigInt.zero;
  final mask = (BigInt.one << 128) - BigInt.one;
  for (final d in digests) {
    var v = BigInt.zero;
    for (var i = 0; i < 16; i++) {
      v = (v << 8) | BigInt.from(d[i]);
    }
    t = (t + v) & mask;
  }
  return t.toRadixString(16).padLeft(32, '0');
}

/// 順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする。
String _orderedHash(List<Uint8List> digests) =>
    hexOf(sha256([for (final d in digests) ...d]).sublist(0, 16));

String _normCell(String c0, int trim, bool num) {
  var c = c0;
  if (trim != 0) c = strip(c);
  if (num) {
    if (strip(c) == '') return '';
    final (v, s) = readNumber(c, 2);
    return fmtDec(v, s);
  }
  return c;
}

List<String> _colnorm(List<(int, List<String>)> rows, int col, int trim, bool num) {
  final out = <String>[];
  for (final (i, r) in rows) {
    try {
      out.add(_normCell(cell(r, col), trim, num));
    } catch (e) {
      if (!isCatch(e)) rethrow;
      throw at(e, '$i');
    }
  }
  return out;
}

(int, int, int) _colOpts(String options) {
  final o = parseOpts(options, const ['header', 'trim', 'num']);
  return (optInt(o, 'header', 0, 1, 0), optInt(o, 'trim', 0, 1, 0), optInt(o, 'num', 0, 1, 0));
}

(int, int, List<int>, List<int>?) _rowOpts(String options, [List<String> allowed = const ['header', 'trim', 'num', 'cols']]) {
  final o = parseOpts(options, allowed);
  return (optInt(o, 'header', 0, 1, 0), optInt(o, 'trim', 0, 1, 0), optCols(o, 'num', maxCols) ?? [], optCols(o, 'cols', maxCols));
}

/// 選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か。
List<String> _rowCells(List<String> row, List<int>? cols, int ncolsAll, int trim, List<int> num, int ri) {
  final cs = cols ?? [for (var c = 1; c <= ncolsAll; c++) c];
  final out = <String>[];
  for (var p = 1; p <= cs.length; p++) {
    final c = cs[p - 1];
    try {
      out.add(_normCell(cell(row, c), trim, num.contains(p)));
    } catch (e) {
      if (!isCatch(e)) rethrow;
      throw at(e, '$ri:$c');
    }
  }
  return out;
}

List<Uint8List> _digests(List<List<String>> table, int h, int t, List<int> num, List<int>? cols) {
  final rows = dataRows(table, h);
  final w = width(table);
  return [for (final (i, r) in rows) _rowDigest(_rowCells(r, cols, w, t, num, i))];
}

List<(BigInt, int)> _readColNums(List<(int, List<String>)> rows, int col, int blankMode) {
  final vals = <(BigInt, int)>[];
  for (final (i, r) in rows) {
    final c = cell(r, col);
    if (strip(c) == '') {
      if (blankMode == 1) throw invalid('$i', '不正な値です', ReconcileTotalsErrorCodes.blankNumber);
      continue;
    }
    try {
      vals.add(readNumber(c, 0));
    } catch (e) {
      if (!isCatch(e)) rethrow;
      throw at(e, '$i');
    }
  }
  return vals;
}

const List<String> _ctKinds = ['sum', 'hash', 'ordhash', 'nonblank', 'blank', 'distinct'];

(List<(int, String)>, String?) _parseCtSpec(String spec) {
  final o = parseOpts(spec, const ['cols', 'table']);
  final items = <(int, String)>[];
  if (o.containsKey('cols')) {
    final parts = o['cols']!.split(',');
    if (parts.length > maxCols) throw invalid('cols', '不正な値です', ReconcileTotalsErrorCodes.badControlSpec);
    for (final p in parts) {
      final i = p.indexOf(':');
      final c = i >= 0 ? p.substring(0, i) : p;
      final k = i >= 0 ? p.substring(i + 1) : '';
      if (!isDig(c) || c.length > 4 || c[0] == '0' || int.parse(c) > maxCols || !_ctKinds.contains(k)) throw invalid('cols', '不正な値です', ReconcileTotalsErrorCodes.badControlSpec);
      items.add((int.parse(c), k));
    }
  }
  final tk = o['table'];
  if (tk != null && tk != 'hash' && tk != 'ordhash') throw invalid('table', '不正な値です', ReconcileTotalsErrorCodes.badControlSpec);
  return (items, tk);
}

(BigInt, String) _totKey(List<String> r) => (isDig(r[0]) ? BigInt.parse(r[0]) : BigInt.zero, r[1]);

int _cmpTot((BigInt, String) a, (BigInt, String) b) {
  final c = a.$1.compareTo(b.$1);
  return c != 0 ? c : cmpStr(a.$2, b.$2);
}

/// 移行の前後の照合: ハッシュ・合計・コントロールトータル・突き合わせ（関数 id `reconcile_totals.total.*`）。
abstract final class ReconcileTotals {
  /// SHA-256 を 16 進で出す（UTF-8）
  static String sha256Hex(String t) {
    surrogateFree(t);
    return hexOf(sha256(utf8.encode(t)));
  }

  /// 列のハッシュ（行の順によらない）
  static String columnHash(List<List<String>> table, int col, String options) {
    try {
      return _origColumnHash(table, col, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalColumnHash, [table, col, options]);
      rethrow;
    }
  }

  static String _origColumnHash(List<List<String>> table, int col, String options) {
    needCol(col);
    final (h, t, n) = _colOpts(options);
    final vals = _colnorm(dataRows(table, h), col, t, n != 0);
    return _setHash(vals.map(_cellDigest));
  }

  /// 列のハッシュ（行の順を含む）
  static String columnHashOrdered(List<List<String>> table, int col, String options) {
    try {
      return _origColumnHashOrdered(table, col, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalColumnHashOrdered, [table, col, options]);
      rethrow;
    }
  }

  static String _origColumnHashOrdered(List<List<String>> table, int col, String options) {
    needCol(col);
    final (h, t, n) = _colOpts(options);
    final vals = _colnorm(dataRows(table, h), col, t, n != 0);
    return _orderedHash([for (final v in vals) _cellDigest(v)]);
  }

  /// 1 行のハッシュ
  static String rowHash(List<String> cells, String options) {
    try {
      return _origRowHash(cells, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalRowHash, [null, options]);
      rethrow;
    }
  }

  static String _origRowHash(List<String> cells, String options) {
    final o = parseOpts(options, const ['trim', 'num']);
    final t = optInt(o, 'trim', 0, 1, 0);
    final num = optCols(o, 'num', maxCols) ?? [];
    if (cells.length > maxCols) throw rangeError('範囲の外です', ReconcileTotalsErrorCodes.rowTooWide);
    return hexOf(_rowDigest(_rowCells(cells, null, cells.length, t, num, 1))).substring(0, 32);
  }

  /// 表のハッシュ（行の順によらない）
  static String tableHash(List<List<String>> table, String options) {
    try {
      return _origTableHash(table, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalTableHash, [null, options]);
      rethrow;
    }
  }

  static String _origTableHash(List<List<String>> table, String options) {
    final (h, t, num, cols) = _rowOpts(options);
    return _setHash(_digests(table, h, t, num, cols));
  }

  /// 表のハッシュ（行の順を含む）
  static String tableHashOrdered(List<List<String>> table, String options) {
    try {
      return _origTableHashOrdered(table, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalTableHashOrdered, [table, options]);
      rethrow;
    }
  }

  static String _origTableHashOrdered(List<List<String>> table, String options) {
    final (h, t, num, cols) = _rowOpts(options);
    return _orderedHash(_digests(table, h, t, num, cols));
  }

  /// 列の合計（小数も正確に）
  static String columnSum(List<List<String>> table, int col, String options) {
    try {
      return _origColumnSum(table, col, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalColumnSum, [table, col, options]);
      rethrow;
    }
  }

  static String _origColumnSum(List<List<String>> table, int col, String options) {
    needCol(col);
    final o = parseOpts(options, const ['header', 'blank']);
    final h = optInt(o, 'header', 0, 1, 0), b = optInt(o, 'blank', 0, 1, 0);
    final (t, s) = sumScaled(_readColNums(dataRows(table, h), col, b));
    return fmtDec(t, s);
  }

  /// キーごとの件数と合計
  static List<List<String>> groupTotals(List<List<String>> table, int kcol, int vcol, String options) {
    try {
      return _origGroupTotals(table, kcol, vcol, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalGroupTotals, [table, kcol, vcol, options]);
      rethrow;
    }
  }

  static List<List<String>> _origGroupTotals(List<List<String>> table, int kcol, int vcol, String options) {
    needCol(kcol);
    needCol(vcol);
    final o = parseOpts(options, const ['header', 'trim']);
    final h = optInt(o, 'header', 0, 1, 0), tr = optInt(o, 'trim', 0, 1, 0);
    final rows = dataRows(table, h);
    final groups = <String, (int, List<(BigInt, int)>)>{};
    final allv = <(BigInt, int)>[];
    for (final (i, r) in rows) {
      var k = cell(r, kcol);
      if (tr != 0) k = strip(k);
      final g = groups.putIfAbsent(k, () => (0, <(BigInt, int)>[]));
      final vs = g.$2;
      groups[k] = (g.$1 + 1, vs);
      final c = cell(r, vcol);
      if (strip(c) != '') {
        (BigInt, int) v;
        try {
          v = readNumber(c, 0);
        } catch (e) {
          if (!isCatch(e)) rethrow;
          throw at(e, '$i');
        }
        vs.add(v);
        allv.add(v);
      }
    }
    var sc = 0;
    for (final v in allv) {
      if (v.$2 > sc) sc = v.$2;
    }
    if (sc > maxScaleSum) throw rangeError('範囲の外です', MigrateErrorCodes.scaleTooLarge);
    final out = <List<String>>[];
    final keys = groups.keys.toList()..sort(cmpStr);
    for (final k in keys) {
      final (n, vs) = groups[k]!;
      final (tot, _) = sumScaled([...vs, (BigInt.zero, sc)]);
      out.add([k, '$n', fmtDec(tot, sc)]);
    }
    return out;
  }

  /// コントロールトータル（件数・合計・ハッシュ）を出す
  static List<List<String>> controlTotals(List<List<String>> table, String spec, String options) {
    try {
      return _origControlTotals(table, spec, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalControlTotals, [table, spec, options]);
      rethrow;
    }
  }

  static List<List<String>> _origControlTotals(List<List<String>> table, String spec, String options) {
    final (items, tk) = _parseCtSpec(spec);
    final (h, t, num, _) = _rowOpts(options, const ['header', 'trim', 'num']);
    final rows = dataRows(table, h);
    final out = <List<String>>[
      ['0', 'rows', '${rows.length}']
    ];
    for (final (col, k) in items) {
      if (k == 'sum') {
        final (ts, sc) = sumScaled(_readColNums(rows, col, 0));
        out.add(['$col', k, fmtDec(ts, sc)]);
        continue;
      }
      final vals = _colnorm(rows, col, t, num.contains(col));
      if (k == 'hash') {
        out.add(['$col', k, _setHash(vals.map(_cellDigest))]);
      } else if (k == 'ordhash') {
        out.add(['$col', k, _orderedHash([for (final v in vals) _cellDigest(v)])]);
      } else if (k == 'nonblank') {
        out.add(['$col', k, '${vals.where((v) => strip(v) != '').length}']);
      } else if (k == 'blank') {
        out.add(['$col', k, '${vals.where((v) => strip(v) == '').length}']);
      } else {
        out.add(['$col', k, '${{for (final v in vals) if (strip(v) != '') v}.length}']);
      }
    }
    if (tk != null) {
      final ds = _digests(table, h, t, num, null);
      out.add(['0', 'table$tk', tk == 'hash' ? _setHash(ds) : _orderedHash(ds)]);
    }
    return out;
  }

  /// 移行の前後のコントロールトータルを突き合わせる
  static List<List<String>> compareTotals(List<List<String>> a, List<List<String>> b) {
    try {
      return _origCompareTotals(a, b);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalCompareTotals, [a, b]);
      rethrow;
    }
  }

  static List<List<String>> _origCompareTotals(List<List<String>> a, List<List<String>> b) {
    final all = [...a, ...b];
    for (final r in all) {
      if (r.length != 3) throw shapeError(); // 表の列の数が決まった形（列|種類|値）と違う
    }
    for (final r in all) {
      if (!isDig(r[0])) throw invalid(null, '不正な値です', ReconcileTotalsErrorCodes.badTotalColumn);
    }
    final da = <(BigInt, String), String>{for (final r in a) _totKey(r): r[2]};
    final db = <(BigInt, String), String>{for (final r in b) _totKey(r): r[2]};
    final out = <List<String>>[];
    final keys = {...da.keys, ...db.keys}.toList()..sort(_cmpTot);
    for (final k in keys) {
      if (da.containsKey(k) && db.containsKey(k)) {
        final x = da[k]!, y = db[k]!;
        var same = x == y;
        if (!same && k.$2 == 'sum') {
          try {
            same = decCmp(readNumber(x), readNumber(y)) == 0;
          } catch (e) {
            if (!isCatch(e)) rethrow;
            same = false;
          }
        }
        out.add(['${k.$1}', k.$2, x, y, same ? 'OK' : 'NG']);
      } else if (da.containsKey(k)) {
        out.add(['${k.$1}', k.$2, da[k]!, '', '前のみ']);
      } else {
        out.add(['${k.$1}', k.$2, '', db[k]!, '後のみ']);
      }
    }
    return out;
  }

  /// 移行の前後で、相手のない行を特定する
  static List<List<String>> unmatchedRows(List<List<String>> before, List<List<String>> after, String options) {
    try {
      return _origUnmatchedRows(before, after, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalUnmatchedRows, [null, null, options]);
      rethrow;
    }
  }

  static List<List<String>> _origUnmatchedRows(List<List<String>> before, List<List<String>> after, String options) {
    final o = parseOpts(options, const ['header', 'trim', 'num', 'cols', 'cols_b']);
    final h = optInt(o, 'header', 0, 1, 0), t = optInt(o, 'trim', 0, 1, 0);
    final num = optCols(o, 'num', maxCols) ?? [];
    final ca = optCols(o, 'cols', maxCols);
    final cb = optCols(o, 'cols_b', maxCols) ?? ca;
    List<(int, String)> digs(List<List<String>> table, List<int>? cols) {
      final w = width(table);
      return [
        for (final (i, r) in dataRows(table, h)) (i, hexOf(_rowDigest(_rowCells(r, cols, w, t, num, i))).substring(0, 32))
      ];
    }

    final da = digs(before, ca), db = digs(after, cb);
    int cmp((int, String) x, (int, String) y) {
      final c = x.$2.compareTo(y.$2);
      return c != 0 ? c : x.$1.compareTo(y.$1);
    }

    final sa = List.of(da)..sort(cmp);
    final sb = List.of(db)..sort(cmp);
    var i = 0, j = 0;
    final ua = <(int, String)>[], ub = <(int, String)>[];
    while (i < sa.length && j < sb.length) {
      if (sa[i].$2 == sb[j].$2) {
        i++;
        j++;
      } else if (sa[i].$2.compareTo(sb[j].$2) < 0) {
        ua.add(sa[i]);
        i++;
      } else {
        ub.add(sb[j]);
        j++;
      }
    }
    ua.addAll(sa.sublist(i));
    ub.addAll(sb.sublist(j));
    int byRow((int, String) x, (int, String) y) => x.$1.compareTo(y.$1);
    ua.sort(byRow);
    ub.sort(byRow);
    return [
      for (final (r, hx) in ua) ['前', '$r', hx],
      for (final (r, hx) in ub) ['後', '$r', hx],
    ];
  }

  /// 行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）
  static List<List<String>> blockHashes(List<List<String>> table, int size, String options) {
    try {
      return _origBlockHashes(table, size, options);
    } catch (lookErr) {
      lookAt(lookErr, ReconcileTotalsErrorLook.totalBlockHashes, [null, size, options]);
      rethrow;
    }
  }

  static List<List<String>> _origBlockHashes(List<List<String>> table, int size, String options) {
    if (size < 1) throw invalid(null, '不正な値です', ReconcileTotalsErrorCodes.badBlockSize);
    if (size > maxLen * 10) throw rangeError('範囲の外です', ReconcileTotalsErrorCodes.blockSizeTooLarge);
    final (h, t, num, cols) = _rowOpts(options);
    final rows = dataRows(table, h);
    final w = width(table);
    final out = <List<String>>[];
    for (var s = 0; s < rows.length; s += size) {
      final blk = rows.sublist(s, s + size > rows.length ? rows.length : s + size);
      final ds = [for (final (i, r) in blk) _rowDigest(_rowCells(r, cols, w, t, num, i))];
      out.add(['${blk.first.$1}', '${blk.last.$1}', _orderedHash(ds)]);
    }
    return out;
  }
}
