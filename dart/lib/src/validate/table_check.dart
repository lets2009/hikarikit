// 表の検査: 規則による誤りの一覧と集計、キーの重複、参照先の有無、行の中の列の間、合計と明細（仕様は 説明書_入力の検査モジュール.md）。
import '../bizcore/errors.dart';
import '../migrate/migrate_core.dart';
import 'rules.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

(int, int, int, int, int) _optsCheck(String options) {
  final o = parseOpts(options, const ['header', 'trim', 'nulls', 'all', 'max_errors']);
  return (
    optInt(o, 'header', 0, 1, 0),
    optInt(o, 'trim', 0, 1, 0),
    optInt(o, 'nulls', 0, 1, 0),
    optInt(o, 'all', 0, 1, 0),
    optInt(o, 'max_errors', 1, 10000000, 1000000)
  );
}

List<int> _keyCols(List<String> cols) {
  if (cols.isEmpty || cols.length > 20) throw invalid(null, '不正な値です', ValidateErrorCodes.badKeyColumns);
  final out = <int>[];
  for (final c in cols) {
    if (!isDig(c) || c.length > 4 || c[0] == '0' || int.parse(c) > maxCols || out.contains(int.parse(c))) throw invalid(null, '不正な値です', ValidateErrorCodes.badKeyColumns);
    out.add(int.parse(c));
  }
  return out;
}

String _tupleKey(Iterable<String> xs) => xs.map((s) => '${s.length}:$s').join('|');

bool _isColStr(String x) => isDig(x) && x.length <= 4 && x[0] != '0' && int.parse(x) <= maxCols;

class _RowRule {
  final String kind;
  final List<int> cols;
  final String? extra;
  _RowRule(this.kind, this.cols, this.extra);
}

const List<String> _rowKinds = ['le', 'lt', 'eq', 'ne', 'sumeq', 'prodeq', 'reqif', 'reqany'];

List<_RowRule> _prepRowRules(List<List<String>> rr) {
  if (rr.length > 10000) throw rangeError('範囲の外です', ValidateErrorCodes.tooManyRules);
  final out = <_RowRule>[];
  int col(String x, String w) {
    if (!_isColStr(x)) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
    return int.parse(x);
  }

  for (var i = 1; i <= rr.length; i++) {
    final r = rr[i - 1];
    final w = 'rules:$i';
    if (r.isEmpty || !_rowKinds.contains(r[0])) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
    final k = r[0];
    if (k == 'le' || k == 'lt' || k == 'eq' || k == 'ne') {
      if ((r.length != 3 && r.length != 4) || (r.length == 4 && r[3] != 'n' && r[3] != 'd' && r[3] != 's')) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
      out.add(_RowRule(k, [col(r[1], w), col(r[2], w)], r.length == 4 ? r[3] : 'n'));
    } else if (k == 'sumeq') {
      if (r.length < 3) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
      out.add(_RowRule(k, [for (final x in r.skip(1)) col(x, w)], null));
    } else if (k == 'prodeq') {
      if (r.length != 4) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
      out.add(_RowRule(k, [for (final x in r.skip(1)) col(x, w)], null));
    } else if (k == 'reqif') {
      if (r.length != 4) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
      out.add(_RowRule(k, [col(r[1], w), col(r[3], w)], r[2]));
    } else {
      if (r.length < 3) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
      out.add(_RowRule(k, [for (final x in r.skip(1)) col(x, w)], null));
    }
  }
  return out;
}

/// 比べるための値にする。n 数・d 日付・s 文字列。読めなければ null。
Object? _readCmp(String v, String t) {
  if (t == 'n') {
    try {
      return readNumber(v, 0);
    } catch (e) {
      if (!isCatch(e)) rethrow;
      return null;
    }
  }
  if (t == 'd') return dateIso(v);
  return v;
}

int _cmp(Object a, Object b, String t) {
  if (t == 'n') return decCmp(a as (BigInt, int), b as (BigInt, int));
  return cmpStr(a as String, b as String);
}

/// 表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id `validate.table.*`）。
abstract final class TableCheck {
  /// 表を検査の定義で検査して、誤りの一覧（行・列・理由の番号と日本語）を返す
  static List<List<String>> check(List<List<String>> table, List<List<String>> rs, String options) {
    try {
      return _origCheck(table, rs, options);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableCheck, [null, rs, options]);
      rethrow;
    }
  }

  static List<List<String>> _origCheck(List<List<String>> table, List<List<String>> rs, String options) {
    final (header, trim, nulls, allf, maxe) = _optsCheck(options);
    final cols = prepRules(rs);
    checkTable(table);
    final out = <List<String>>[];
    final colKeys = cols.keys.toList()..sort();
    for (var ri = 1; ri <= table.length; ri++) {
      final row = table[ri - 1];
      if (header != 0 && ri == 1) continue;
      for (final col in colKeys) {
        final raw = cell(row, col);
        final v = trim != 0 ? strip(raw) : raw;
        final blank = nulls != 0 ? isBlank(v) : strip(v) == '';
        for (final (kind, p) in cols[col]!) {
          final code = rules[kind]!.code;
          bool bad;
          if (kind == 'required') {
            bad = blank;
          } else if (blank) {
            continue;
          } else {
            try {
              bad = !runRule(kind, v, p);
            } catch (e) {
              if (!isCatch(e)) rethrow; // 各規則の関数が読み取りの失敗を自分で偽にするので、この例外は来ない // coverage:ignore-line
              bad = true;
            }
          }
          if (bad) {
            out.add(['$ri', '$col', '$code', reasons[code]!, raw]);
            if (out.length >= maxe) return out;
            if (allf == 0) break;
            if (kind == 'required') break;
          }
        }
      }
    }
    return out;
  }

  /// 誤りの一覧を理由ごとに数える
  static List<List<String>> summary(List<List<String>> errors) {
    try {
      return _origSummary(errors);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableSummary, [errors]);
      rethrow;
    }
  }

  static List<List<String>> _origSummary(List<List<String>> errors) {
    final cnt = <BigInt, int>{};
    for (final r in errors) {
      if (r.length != 5) throw shapeError(); // 誤りの一覧は 行|列|番号|理由|値 の 5 列
    }
    for (final r in errors) {
      if (!isDig(r[2])) throw invalid(null, '不正な値です', ValidateErrorCodes.badErrorList);
      final k = BigInt.parse(r[2]);
      cnt[k] = (cnt[k] ?? 0) + 1;
    }
    final ks = cnt.keys.toList()..sort();
    return [
      for (final k in ks) ['$k', k < BigInt.from(100000) ? (reasons[k.toInt()] ?? '') : '', '${cnt[k]}']
    ];
  }

  /// キーの重複を見つける
  static List<List<String>> findDuplicates(List<List<String>> table, List<String> keys, String options) {
    try {
      return _origFindDuplicates(table, keys, options);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableFindDuplicates, [null, keys, options]);
      rethrow;
    }
  }

  static List<List<String>> _origFindDuplicates(List<List<String>> table, List<String> keys, String options) {
    final o = parseOpts(options, const ['header', 'fold', 'skip_blank']);
    final header = optInt(o, 'header', 0, 1, 0), fold = optInt(o, 'fold', 0, 7, 0), skip = optInt(o, 'skip_blank', 0, 1, 0);
    final kc = _keyCols(keys);
    final seen = <String, int>{};
    final out = <List<String>>[];
    for (final (ri, row) in dataRows(table, header)) {
      final cs = [for (final c in kc) cell(row, c)];
      if (skip != 0 && cs.every((x) => strip(x) == '')) continue;
      final k = _tupleKey(cs.map((x) => foldKey(x, fold)));
      if (seen.containsKey(k)) {
        out.add(['$ri', '${seen[k]}', ...cs]);
      } else {
        seen[k] = ri;
      }
    }
    return out;
  }

  /// コードが別の表にあるか調べる（参照の検査）
  static List<List<String>> checkRef(
      List<List<String>> table, List<String> cols, List<List<String>> ref, List<String> refcols, String options) {
    try {
      return _origCheckRef(table, cols, ref, refcols, options);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableCheckRef, [null, cols, null, refcols, options]);
      rethrow;
    }
  }

  static List<List<String>> _origCheckRef(
      List<List<String>> table, List<String> cols, List<List<String>> ref, List<String> refcols, String options) {
    final o = parseOpts(options, const ['header', 'ref_header', 'fold', 'skip_blank']);
    final header = optInt(o, 'header', 0, 1, 0), rheader = optInt(o, 'ref_header', 0, 1, 0);
    final fold = optInt(o, 'fold', 0, 7, 0), skip = optInt(o, 'skip_blank', 0, 1, 1);
    final kc = _keyCols(cols), rc = _keyCols(refcols);
    if (kc.length != rc.length) throw invalid(null, '不正な値です', ValidateErrorCodes.keyColumnCountMismatch);
    final keys = {
      for (final (_, r) in dataRows(ref, rheader)) _tupleKey([for (final c in rc) foldKey(cell(r, c), fold)])
    };
    final out = <List<String>>[];
    for (final (ri, row) in dataRows(table, header)) {
      final cs = [for (final c in kc) cell(row, c)];
      if (skip != 0 && cs.every((x) => strip(x) == '')) continue;
      if (!keys.contains(_tupleKey(cs.map((x) => foldKey(x, fold))))) {
        out.add(['$ri', kc.join('+'), '191', reasons[191]!, cs.join(',')]);
      }
    }
    return out;
  }

  /// 行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）
  static List<List<String>> checkRows(List<List<String>> table, List<List<String>> rr, String options) {
    try {
      return _origCheckRows(table, rr, options);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableCheckRows, [null, rr, options]);
      rethrow;
    }
  }

  static List<List<String>> _origCheckRows(List<List<String>> table, List<List<String>> rr, String options) {
    final o = parseOpts(options, const ['header', 'trim']);
    final header = optInt(o, 'header', 0, 1, 0), trim = optInt(o, 'trim', 0, 1, 0);
    final rs = _prepRowRules(rr);
    final out = <List<String>>[];
    for (final (ri, row) in dataRows(table, header)) {
      String g(int c) {
        final v = cell(row, c);
        return trim != 0 ? strip(v) : v;
      }

      for (final rule in rs) {
        final k = rule.kind, cols = rule.cols, extra = rule.extra;
        final vals = [for (final c in cols) g(c)];
        void err(int code) =>
            out.add(['$ri', cols.join('+'), '$code', reasons[code]!, vals.join(',')]);

        if (k == 'le' || k == 'lt' || k == 'eq' || k == 'ne') {
          final a = vals[0], b = vals[1];
          if (strip(a) == '' || strip(b) == '') continue;
          final x = _readCmp(a, extra!), y = _readCmp(b, extra);
          if (x == null || y == null) {
            err(185);
            continue;
          }
          final c = _cmp(x, y, extra);
          final bad = switch (k) { 'le' => c > 0, 'lt' => c >= 0, 'eq' => c != 0, _ => c == 0 };
          if (bad) err(const {'le': 181, 'lt': 182, 'eq': 183, 'ne': 184}[k]!);
        } else if (k == 'sumeq') {
          if (strip(vals[0]) == '') continue;
          (BigInt, int) tot;
          final parts = <(BigInt, int)>[];
          try {
            tot = readNumber(vals[0], 0);
            for (final v in vals.skip(1)) {
              if (strip(v) != '') parts.add(readNumber(v, 0));
            }
          } catch (e) {
            if (!isCatch(e)) rethrow;
            err(185);
            continue;
          }
          final (s, sc) = sumScaled([...parts, (BigInt.zero, 0)], false);
          if (decCmp(tot, (s, sc)) != 0) err(186);
        } else if (k == 'prodeq') {
          if (vals.any((v) => strip(v) == '')) continue;
          (BigInt, int) tot, a, b;
          try {
            tot = readNumber(vals[0], 0);
            a = readNumber(vals[1], 0);
            b = readNumber(vals[2], 0);
          } catch (e) {
            if (!isCatch(e)) rethrow;
            err(185);
            continue;
          }
          if (decCmp(tot, (a.$1 * b.$1, a.$2 + b.$2)) != 0) err(187);
        } else if (k == 'reqif') {
          if (vals[0] == extra && strip(vals[1]) == '') err(188);
        } else {
          if (vals.every((v) => strip(v) == '')) err(189);
        }
      }
    }
    return out;
  }

  /// 合計が明細の和と合うか調べる
  static List<List<String>> checkSum(List<List<String>> detail, List<List<String>> totals, String spec) {
    try {
      return _origCheckSum(detail, totals, spec);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.tableCheckSum, [null, null, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origCheckSum(List<List<String>> detail, List<List<String>> totals, String spec) {
    final o = parseOpts(spec, const ['key', 'value', 'tkey', 'tvalue', 'header', 'total_header', 'trim'],
        const ['key', 'value', 'tkey', 'tvalue']);
    final cs = <int>[];
    for (final name in const ['key', 'value', 'tkey', 'tvalue']) {
      final v = o[name]!;
      if (!_isColStr(v)) throw invalid(name, '不正な値です', ValidateErrorCodes.badSumColumn);
      cs.add(int.parse(v));
    }
    final kcol = cs[0], vcol = cs[1], tkcol = cs[2], tvcol = cs[3];
    final h = optInt(o, 'header', 0, 1, 0), th = optInt(o, 'total_header', 0, 1, 0), trim = optInt(o, 'trim', 0, 1, 0);

    String key(List<String> r, int c) {
      final v = cell(r, c);
      return trim != 0 ? strip(v) : v;
    }

    final sums = <String, List<(BigInt, int)>>{};
    final badRows = <int>[];
    for (final (ri, r) in dataRows(detail, h)) {
      final k = key(r, kcol);
      final v = cell(r, vcol);
      if (strip(v) == '') {
        sums.putIfAbsent(k, () => []);
        continue;
      }
      try {
        sums.putIfAbsent(k, () => []).add(readNumber(v, 0));
      } catch (e) {
        if (!isCatch(e)) rethrow;
        sums.putIfAbsent(k, () => []);
        badRows.add(ri);
      }
    }
    final out203 = [
      for (final ri in badRows) ['$ri', '$vcol', '203', reasons[203]!, cell(detail[ri - 1], vcol)]
    ];
    final tkeys = <String>{};
    final e201 = <List<String>>[], t203 = <List<String>>[];
    for (final (ri, r) in dataRows(totals, th)) {
      final k = key(r, tkcol);
      tkeys.add(k);
      final tv = cell(r, tvcol);
      if (strip(tv) == '') continue;
      (BigInt, int) t;
      try {
        t = readNumber(tv, 0);
      } catch (e) {
        if (!isCatch(e)) rethrow;
        t203.add(['$ri', '$tvcol', '203', reasons[203]!, tv]);
        continue;
      }
      final (s, sc) = sumScaled([...(sums[k] ?? <(BigInt, int)>[]), (BigInt.zero, 0)], false);
      if (decCmp(t, (s, sc)) != 0) e201.add(['$ri', '$tvcol', '201', reasons[201]!, '$tv/${fmtDec(s, sc)}']);
    }
    final e202 = [
      for (final (ri, r) in dataRows(detail, h))
        if (!tkeys.contains(key(r, kcol))) ['$ri', '$kcol', '202', reasons[202]!, cell(r, kcol)]
    ];
    return [...e201, ...e202, ...out203, ...t203];
  }
}
