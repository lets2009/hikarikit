/// 帳票の組み立て（report.break.*・report.page.*・report.format.*）。仕様は docs/report.md・docs/report-design.md。
library;

import '../com_error_codes.dart';
import '../bizcore/bizcore.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const int _keyMax = 8;
const int _perPageMax = 1000;

bool _digits(String s) {
  if (s.isEmpty) return false;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c < 0x30 || c > 0x39) return false;
  }
  return true;
}

/// `1,2,3`（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what。
List<int> _cols(String s, String what) {
  if (s == '') return [];
  final out = <int>[];
  for (final p in s.split(',')) {
    if (!_digits(p) || p.length > 4 || int.parse(p) < 1) throw invalid(what, '列番号が不正です', ReportErrorCodes.badColumnList);
    final v = int.parse(p);
    if (out.contains(v)) throw invalid(what, '列番号が重複しています', ReportErrorCodes.badColumnList);
    out.add(v);
  }
  return out;
}

/// 全部の行の列数が同じであること（列数を返す）。
int _rect(List<List<String>> rows, [int minw = 1]) {
  if (rows.isEmpty) return 0;
  final w = rows[0].length;
  for (final r in rows) {
    if (r.length != w) throw invalid(null, '行の列数がそろっていません', ReportErrorCodes.raggedRows);
  }
  if (w < minw) throw invalid(null, '列がありません', ReportErrorCodes.noColumns);
  return w;
}

/// 各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0。
List<int> _levels(List<List<String>> rows, List<int> keys) {
  final out = <int>[];
  for (var i = 0; i < rows.length; i++) {
    var lv = 0;
    if (i > 0) {
      for (var j = 0; j < keys.length; j++) {
        if (rows[i][keys[j] - 1] != rows[i - 1][keys[j] - 1]) {
          lv = j + 1;
          break;
        }
      }
    }
    out.add(lv);
  }
  return out;
}

const List<String> _breakKnown = [
  'keys', 'sum', 'grand', 'labelcol', 'single', 'detail', 'g', //
  's1', 's2', 's3', 's4', 's5', 's6', 's7', 's8',
];
const List<String> _runKnown = ['keys', 'sum'];
const List<String> _pageKnown = ['head', 'keep', 'newpage'];
const List<String> _blankKnown = ['cols', 'mode', 'starts'];

/// キーが変わる所（report.break.*）
abstract final class Break {
  /// キーが変わる所に小計・合計の行を入れる（先頭の列は D・Sn・G の種類）
  static List<List<String>> insertTotals(List<List<String>> table, String spec) {
    try {
      return _origInsertTotals(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.breakInsertTotals, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origInsertTotals(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _breakKnown);
    final keys = _cols(sp['keys'] ?? '', 'keys');
    final sums = _cols(sp['sum'] ?? '', 'sum');
    final grand = specInt(sp, 'grand', lo: 0, hi: 1, defaultValue: 1);
    final single = specInt(sp, 'single', lo: 0, hi: 1, defaultValue: 1);
    final detail = specInt(sp, 'detail', lo: 0, hi: 1, defaultValue: 1);
    final lc = sp['labelcol'];
    int? labelcol;
    if (lc != null) {
      final lcs = _cols(lc, 'labelcol');
      if (lcs.length != 1) throw invalid('labelcol', 'labelcol は列 1 つです', ReportErrorCodes.badLabelColumn);
      labelcol = lcs[0];
    }
    if (keys.length > _keyMax) throw invalid('keys', 'キーは 8 つまでです', ReportErrorCodes.tooManyKeys);
    if (keys.toSet().intersection(sums.toSet()).isNotEmpty) throw invalid('sum', 'キーの列は合計できません', ReportErrorCodes.sumKeyOverlap);
    if (labelcol != null && (keys.contains(labelcol) || sums.contains(labelcol))) {
      throw invalid('labelcol', '見出しの列がキー・合計の列と重なっています', ReportErrorCodes.badLabelColumn);
    }
    final nKeys = keys.length;
    final labels = <int, String>{};
    for (var j = 1; j <= nKeys; j++) {
      labels[j] = sp['s$j'] ?? '小計';
    }
    final glabel = sp['g'] ?? '合計';
    for (final name in sp.keys) {
      if (name.startsWith('s') && _digits(name.substring(1)) && int.parse(name.substring(1)) > nKeys) {
        throw invalid(name, 'キーの数より大きい段の見出しです', ReportErrorCodes.badLevelLabel);
      }
    }
    final w = _rect(rows);
    for (final c in [...keys, ...sums, if (labelcol != null) labelcol]) {
      if (c > w) throw invalid(null, '列番号が列数を超えています', ReportErrorCodes.columnOutOfTable);
    }
    if (rows.isEmpty) return [];
    // 合計する列ごとの桁数
    final sc = <int, int>{};
    final xs = <int, List<int>>{};
    for (final c in sums) {
      final ps = [for (final r in rows) parseDec(r[c - 1])];
      final S = ps.map((p) => p.$2).reduce((a, b) => a > b ? a : b);
      sc[c] = S;
      xs[c] = [for (final p in ps) rescale(p.$1, p.$2, S)];
    }
    final lv = _levels(rows, keys);
    final n = rows.length;
    final out = <List<String>>[];
    // 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは 64 ビットを超えてよい（出力する小計・合計だけ答えとして確かめる）
    List<Map<int, BigInt>> fresh() => [for (var i = 0; i <= nKeys; i++) {for (final c in sums) c: BigInt.zero}];
    final acc = fresh();
    final cnt = List<int>.filled(nKeys + 1, 0);

    List<String> totalRow(int level, int iLast) {
      final row = List<String>.filled(w, '');
      for (var j = 0; j < level; j++) {
        row[keys[j] - 1] = rows[iLast][keys[j] - 1];
      }
      for (final c in sums) {
        row[c - 1] = fmtAns(acc[level][c]!, sc[c]!);
      }
      if (labelcol != null) row[labelcol - 1] = level >= 1 ? labels[level]! : glabel;
      return [level >= 1 ? 'S$level' : 'G', ...row];
    }

    void close(int levelFrom, int iLast) {
      for (var lev = nKeys; lev >= levelFrom; lev--) {
        if (cnt[lev] >= 2 || single == 1) out.add(totalRow(lev, iLast));
        acc[lev] = {for (final c in sums) c: BigInt.zero};
        cnt[lev] = 0;
      }
    }

    for (var i = 0; i < n; i++) {
      if (i > 0 && lv[i] > 0) close(lv[i], i - 1);
      if (detail == 1) out.add(['D', ...rows[i]]);
      for (var lev = 0; lev <= nKeys; lev++) {
        for (final c in sums) {
          acc[lev][c] = acc[lev][c]! + xs[c]![i].big;
        }
        cnt[lev]++;
      }
    }
    close(1, n - 1);
    if (grand == 1) out.add(totalRow(0, n - 1));
    return out;
  }

  /// 各行の切れ目の段
  static List<int> breakLevels(List<List<String>> table, String keys) {
    try {
      return _origBreakLevels(table, keys);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.breakBreakLevels, [table, keys]);
      rethrow;
    }
  }

  static List<int> _origBreakLevels(List<List<String>> table, String keys) {
    final rows = needRows(table);
    final ks = _cols(keys, 'keys');
    if (ks.length > _keyMax) throw invalid('keys', 'キーは 8 つまでです', ReportErrorCodes.tooManyKeys);
    final w = _rect(rows);
    if (ks.any((k) => k > w)) throw invalid(null, '列番号が列数を超えています', ReportErrorCodes.columnOutOfTable);
    return _levels(rows, ks);
  }

  /// キーごとの累計
  static List<String> runningTotal(List<List<String>> table, String spec) {
    try {
      return _origRunningTotal(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.breakRunningTotal, [table, spec]);
      rethrow;
    }
  }

  static List<String> _origRunningTotal(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _runKnown);
    final keys = _cols(sp['keys'] ?? '', 'keys');
    final sc = _cols(sp['sum'] ?? '', 'sum');
    if (sc.length != 1) throw invalid('sum', 'sum は列 1 つです', ReportErrorCodes.badSumCount);
    if (keys.length > _keyMax) throw invalid('keys', 'キーは 8 つまでです', ReportErrorCodes.tooManyKeys);
    final w = _rect(rows);
    if ([...keys, ...sc].any((k) => k > w)) throw invalid(null, '列番号が列数を超えています', ReportErrorCodes.columnOutOfTable);
    final ps = [for (final r in rows) parseDec(r[sc[0] - 1])];
    if (rows.isEmpty) return [];
    final S = ps.map((p) => p.$2).reduce((a, b) => a > b ? a : b);
    final xs = [for (final p in ps) rescale(p.$1, p.$2, S)];
    final lv = _levels(rows, keys);
    final out = <String>[];
    var t = BigInt.zero;
    for (var i = 0; i < xs.length; i++) {
      if (lv[i] > 0) t = BigInt.zero;
      t += xs[i].big;
      out.add(fmtAns(t, S));
    }
    return out;
  }
}

List<String> _kinds(List<String> ks) {
  for (final k in ks) {
    final ok = k == 'D' ||
        k == 'G' ||
        (k.length == 2 && k[0] == 'S' && k.codeUnitAt(1) >= 0x31 && k.codeUnitAt(1) <= 0x38);
    if (!ok) throw invalid(null, '行の種類が不正です', ReportErrorCodes.badRowKind);
  }
  return ks;
}

List<int> _pageStarts(List<String> kinds, int perPage, Map<String, String> sp) {
  final head = specInt(sp, 'head', lo: 0, hi: _perPageMax, defaultValue: 0);
  final keep = specInt(sp, 'keep', lo: 0, hi: 1, defaultValue: 1);
  final newpage = specInt(sp, 'newpage', lo: 0, hi: _keyMax, defaultValue: 0);
  final cap = perPage - head;
  if (cap < 1) throw invalid('head', '見出しの行数が 1 ページの行数以上です', ReportErrorCodes.headTooLarge);
  final n = kinds.length;
  final starts = <int>[];
  if (n == 0) return starts;
  var pageStart = 0;
  starts.add(0);
  var forced = false;
  for (var i = 0; i < n; i++) {
    if (i > pageStart) {
      final cnt = i - pageStart;
      var newp = false;
      var j = i;
      if (forced) {
        newp = true;
        j = i;
      } else if (cnt >= cap) {
        newp = true;
        j = i;
        if (keep == 1 && kinds[i] != 'D') {
          var t = i;
          while (t > pageStart + 1 && kinds[t] != 'D') {
            t--;
          }
          if (kinds[t] == 'D') j = t;
        }
      }
      if (newp) {
        starts.add(j);
        pageStart = j;
      }
    }
    final k = kinds[i];
    forced = newpage > 0 && k[0] == 'S' && int.parse(k[1]) <= newpage;
  }
  return starts;
}

int _perPage(int v) {
  if (v < 1) throw invalid(null, '1 ページの行数は 1 以上です', ReportErrorCodes.perPageTooSmall);
  if (v > _perPageMax) throw rangeError('1 ページの行数は 1000 までです', ReportErrorCodes.perPageTooLarge);
  return v;
}

/// 改ページ（report.page.*）
abstract final class Page {
  /// 各ページの先頭の行（1 始まり）
  static List<int> breaks(List<String> kinds, int perPage, String spec) {
    try {
      return _origBreaks(kinds, perPage, spec);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.pageBreaks, [kinds, perPage, spec]);
      rethrow;
    }
  }

  static List<int> _origBreaks(List<String> kinds, int perPage, String spec) {
    final ks = _kinds(needList(kinds));
    final pp = _perPage(perPage);
    final sp = parseSpec(spec, _pageKnown);
    return [for (final s in _pageStarts(ks, pp, sp)) s + 1];
  }

  /// 各行のページ番号
  static List<int> numbers(List<String> kinds, int perPage, String spec) {
    try {
      return _origNumbers(kinds, perPage, spec);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.pageNumbers, [kinds, perPage, spec]);
      rethrow;
    }
  }

  static List<int> _origNumbers(List<String> kinds, int perPage, String spec) {
    final ks = _kinds(needList(kinds));
    final pp = _perPage(perPage);
    final sp = parseSpec(spec, _pageKnown);
    final starts = _pageStarts(ks, pp, sp);
    final out = <int>[];
    var pg = 0, nxt = 0;
    for (var i = 0; i < ks.length; i++) {
      while (nxt < starts.length && starts[nxt] <= i) {
        pg++;
        nxt++;
      }
      out.add(pg);
    }
    return out;
  }

  /// ページごとの繰越（ページ|前頁から|このページ|次頁へ）
  static List<List<String>> carry(List<String> amounts, List<int> pages) {
    try {
      return _origCarry(amounts, pages);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.pageCarry, [amounts, pages]);
      rethrow;
    }
  }

  static List<List<String>> _origCarry(List<String> amounts, List<int> pages) {
    final items = needList(amounts);
    final ps = needList(pages);
    if (items.length != ps.length) throw invalid(null, '件数が違います', ReportErrorCodes.countMismatch);
    if (ps.isEmpty) return [];
    var bad = ps[0] != 1;
    for (var i = 0; i + 1 < ps.length && !bad; i++) {
      final dd = ps[i + 1] - ps[i];
      if (dd != 0 && dd != 1) bad = true;
    }
    if (bad) throw invalid(null, 'ページ番号は 1 から 0 か 1 ずつ増えます', ReportErrorCodes.badPageNumbers);
    final parsed = [for (final a in items) a != '' ? parseDec(a) : null];
    var S = 0;
    for (final pr in parsed) {
      if (pr != null && pr.$2 > S) S = pr.$2;
    }
    final xs = [for (final pr in parsed) pr != null ? rescale(pr.$1, pr.$2, S) : 0];
    final npage = ps.last;
    final tot = List<BigInt>.filled(npage + 1, BigInt.zero);
    for (var i = 0; i < ps.length; i++) {
      tot[ps[i]] += xs[i].big;
    }
    final out = <List<String>>[];
    var cin = BigInt.zero;
    for (var p = 1; p <= npage; p++) {
      final cout = cin + tot[p];
      out.add(['$p', fmtAns(cin, S), fmtAns(tot[p], S), fmtAns(cout, S)]);
      cin = cout;
    }
    return out;
  }
}

int _cpWidth(int o) {
  if (o < 0x20 || o == 0x7F) throw invalid(null, '制御文字は幅を決められません', ReportErrorCodes.controlChar);
  if ((o >= 0x20 && o <= 0x7E) || (o >= 0xFF61 && o <= 0xFF9F)) return 1;
  return 2;
}

int _width(String s) {
  var w = 0;
  for (final o in s.runes) {
    w += _cpWidth(o);
  }
  return w;
}

const String _fwDigit = '０１２３４５６７８９';

int _needRange(int v, int lo, int hi, [String code = ComErrorCodes.badEnum]) {
  if (v < lo || v > hi) throw invalid(null, '範囲の外です', code);
  return v;
}

/// 表示の整え（report.format.*）
abstract final class Format {
  /// 同じ値の繰り返しを空にする
  static List<List<String>> blankRepeats(List<List<String>> table, String spec) {
    try {
      return _origBlankRepeats(table, spec);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.formatBlankRepeats, [table, spec]);
      rethrow;
    }
  }

  static List<List<String>> _origBlankRepeats(List<List<String>> table, String spec) {
    final rows = needRows(table);
    final sp = parseSpec(spec, _blankKnown);
    final cols = _cols(sp['cols'] ?? '', 'cols');
    final mode = specInt(sp, 'mode', lo: 0, hi: 1, defaultValue: 0);
    final st = _cols(sp['starts'] ?? '', 'starts');
    final w = _rect(rows);
    if (cols.any((c) => c > w)) throw invalid(null, '列番号が列数を超えています', ReportErrorCodes.columnOutOfTable);
    final starts = st.toSet();
    final out = <List<String>>[];
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final row = [...r];
      if (i > 0 && !starts.contains(i + 1)) {
        final prev = rows[i - 1];
        var same = true;
        for (final c in cols) {
          final eq = r[c - 1] == prev[c - 1];
          if (mode == 0) {
            same = same && eq;
            if (same) row[c - 1] = '';
          } else if (eq) {
            row[c - 1] = '';
          }
        }
      }
      out.add(row);
    }
    return out;
  }

  /// 表示の幅（半角 1・全角 2）
  static int displayWidth(String text) {
    try {
      return _origDisplayWidth(text);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.formatDisplayWidth, [text]);
      rethrow;
    }
  }

  static int _origDisplayWidth(String text) => _width(text);

  /// 幅にそろえる（align 0 左・1 右・2 中央。overflow 0 エラー・1 切る）
  static String fit(String text, int width, int align, int overflow) {
    try {
      return _origFit(text, width, align, overflow);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.formatFit, [text, width, align, overflow]);
      rethrow;
    }
  }

  static String _origFit(String text, int width, int align, int overflow) {
    final w = _needRange(width, 0, 1000, ReportErrorCodes.badWidth);
    final al = _needRange(align, 0, 2);
    final ov = _needRange(overflow, 0, 1);
    var tw = _width(text);
    if (tw > w) {
      if (ov == 0) throw rangeError('幅に入りません', ReportErrorCodes.textTooWide);
      final cut = StringBuffer();
      var acc = 0;
      for (final ch in text.runes) {
        final cw = _cpWidth(ch);
        if (acc + cw > w) break;
        cut.writeCharCode(ch);
        acc += cw;
      }
      text = cut.toString();
      tw = acc;
    }
    final extra = w - tw;
    if (al == 0) return text + ' ' * extra;
    if (al == 1) return ' ' * extra + text;
    final left = extra ~/ 2;
    return ' ' * left + text + ' ' * (extra - left);
  }

  /// 金額の整形
  static String amount(String value, int width, int negStyle, bool comma, bool fullwidth) {
    try {
      return _origAmount(value, width, negStyle, comma, fullwidth);
    } catch (lookErr) {
      lookAt(lookErr, ReportErrorLook.formatAmount, [value, width, negStyle]);
      rethrow;
    }
  }

  static String _origAmount(String value, int width, int negStyle, bool comma, bool fullwidth) {
    final (m, sc) = parseDec(value);
    final w = _needRange(width, 0, 1000, ReportErrorCodes.badWidth);
    final ns = _needRange(negStyle, 0, 4);
    final neg = m < 0;
    final body = fmtDec(m.abs(), sc);
    final dot = body.indexOf('.');
    var ip = dot < 0 ? body : body.substring(0, dot);
    final fp = dot < 0 ? '' : body.substring(dot + 1);
    if (comma) {
      final g = <String>[];
      while (ip.length > 3) {
        g.add(ip.substring(ip.length - 3));
        ip = ip.substring(0, ip.length - 3);
      }
      g.add(ip);
      ip = g.reversed.join(',');
    }
    var s = ip + (fp.isNotEmpty ? '.$fp' : '');
    if (fullwidth) {
      final res = StringBuffer();
      for (var i = 0; i < s.length; i++) {
        final ch = s[i];
        if (ch == ',') {
          res.write('，');
        } else if (ch == '.') {
          res.write('．');
        } else {
          res.write(_fwDigit[int.parse(ch)]);
        }
      }
      s = res.toString();
    }
    if (neg) {
      if (ns == 0) {
        s = (fullwidth ? '－' : '-') + s;
      } else if (ns == 1) {
        s = '▲$s';
      } else if (ns == 2) {
        s = '△$s';
      } else if (ns == 3) {
        s = fullwidth ? '（$s）' : '($s)';
      } else {
        s = s + (fullwidth ? '－' : '-');
      }
    }
    final tw = _width(s);
    if (tw > w && w > 0) throw rangeError('幅に入りません', ReportErrorCodes.textTooWide);
    final pad = fullwidth ? '　' : ' ';
    if (w > 0) {
      final unit = fullwidth ? 2 : 1;
      final k = (w - tw) ~/ unit;
      s = pad * k + s;
      if ((w - tw) % unit != 0) s = ' $s';
    }
    return s;
  }
}
