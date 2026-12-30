// 変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（仕様は 説明書_データ移行モジュール.md）。
//
// 既存のモジュール（カナ・名寄せ・電話番号・和暦・日付の読み書き・CP932・検査数字）の関数を、種類の名前で呼べる。
import '../bizcore/errors.dart';
import '../dates/wareki.dart';
import '../dates_calc/core.dart' show Ymd;
import '../dates_text/date_text.dart';
import '../nayose/nayose.dart';
import '../number/check_digits.dart';
import '../number/phone_numbers.dart';
import '../text/cp932.dart';
import '../text/kana.dart';
import 'migrate_core.dart';
import 'value.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

typedef _KFn = String Function(String t, List<Object> p);

class _Kind {
  final List<PSpec> spec;
  final bool readsNumber; // 読み取りの種類か（空は空のまま）
  final _KFn? fn;
  const _Kind(this.spec, this.readsNumber, this.fn);
}

Ymd _parseDate(String t) => DateText.parseDate(strip(t));

String _nay(String Function(String) f, String t) => lib(() => f(t));

PSpec _i(int lo, int hi, [int? d]) => PSpec.int_(lo, hi, d);

final Map<String, _Kind> _kinds = {
  'copy': _Kind([], false, (t, p) => t),
  'trim': _Kind([], false, (t, p) => strip(t)),
  'const': _Kind([const PSpec.str(null)], false, (t, p) => p[0] as String),
  'default': _Kind([const PSpec.str(null)], false, (t, p) => isBlank(t) ? p[0] as String : t),
  'blank': _Kind([], false, (t, p) => isBlank(t) ? '' : t),
  'upper': _Kind([], false, (t, p) => asciiUpper(t)),
  'lower': _Kind([], false, (t, p) => asciiLower(t)),
  'substr': _Kind([_i(1, maxLen), _i(0, maxLen)], false, (t, p) => MigrateValue.substr(t, p[0] as int, p[1] as int)),
  'split': _Kind([const PSpec.strn(null), _i(1, maxLen)], false,
      (t, p) => MigrateValue.splitPart(t, p[0] as String, p[1] as int)),
  'pad': _Kind([
    _i(0, maxLen),
    const PSpec.str('0'),
    const PSpec.enum_(['L', 'R'], 'L'),
  ], false, (t, p) => MigrateValue.pad(t, p[0] as int, p[1] as String, p[2] == 'L' ? 0 : 1)),
  'replace': _Kind([const PSpec.strn(null), const PSpec.str(null)], false,
      (t, p) => t.replaceAll(p[0] as String, p[1] as String)),
  'digits': _Kind([], false, (t, p) => String.fromCharCodes(foldWidth(t).runes.where((c) => c >= 0x30 && c <= 0x39))),
  'fit': _Kind([
    _i(1, maxLen),
    const PSpec.enum_(['chars', 'cp932', 'utf8'], 'chars'),
    const PSpec.enum_(['cut', 'error'], 'cut'),
  ], false, (t, p) {
    const units = ['chars', 'cp932', 'utf8'];
    return MigrateValue.fitText(t, p[0] as int, units.indexOf(p[1] as String), ['cut', 'error'].indexOf(p[2] as String));
  }),
  'bool': _Kind([const PSpec.str('true'), const PSpec.str('false')], true,
      (t, p) => parseBool(t)! ? p[0] as String : p[1] as String),
  'number': _Kind([_i(0, 2, 0)], true, (t, p) => MigrateValue.parseNumber(t, p[0] as int)),
  'scale': _Kind([_i(0, 18), _i(0, 3, 1)], true, (t, p) => MigrateValue.setScale(t, p[0] as int, p[1] as int)),
  'decimal': _Kind([_i(1, 38), _i(0, 38), _i(0, 3, 1)], true,
      (t, p) => MigrateValue.fitDecimal(t, p[0] as int, p[1] as int, p[2] as int)),
  'int': _Kind([
    const PSpec.enum_(['8', '16', '32', '64'], '64'),
    const PSpec.enum_(['0', '1'], '1'),
  ], true, (t, p) => MigrateValue.fitInt(t, int.parse(p[0] as String), p[1] == '1')),
  'date': _Kind([], true, (t, p) => _parseDate(t).toString()),
  'wareki': _Kind([], true, (t, p) => lib(() => Wareki.parse(strip(t))).toString()),
  'date_format': _Kind([const PSpec.strn(null)], true, (t, p) => DateText.formatDate(_parseDate(t), p[0] as String)),
  'year_month': _Kind([], true, (t, p) => DateText.parseYearMonth(strip(t))),
  'wareki_format': _Kind([_i(0, 3, 0)], true, (t, p) {
    final d = _parseDate(t);
    return lib(() => Wareki.format(d, WarekiStyle.values[p[0] as int]));
  }),
  'hankaku': _Kind([_i(0, 15, 15)], false, (t, p) => lib(() => Kana.toHankaku(t, p[0] as int))),
  'zenkaku': _Kind([_i(0, 15, 15)], false, (t, p) => lib(() => Kana.toZenkaku(t, p[0] as int))),
  'hira2kata': _Kind([], false, (t, p) => lib(() => Kana.hiraganaToKatakana(t))),
  'kata2hira': _Kind([], false, (t, p) => lib(() => Kana.katakanaToHiragana(t))),
  'nayose_text': _Kind([_i(0, 255, 63)], false, (t, p) => lib(() => Nayose.normalizeText(t, p[0] as int))),
  'nayose_company': _Kind([_i(0, 255, 63), _i(0, 2, 0)], false,
      (t, p) => lib(() => Nayose.normalizeCompany(t, p[0] as int, p[1] as int))),
  'nayose_person': _Kind([_i(0, 255, 63)], false, (t, p) => lib(() => Nayose.normalizePerson(t, p[0] as int))),
  'nayose_kana': _Kind([_i(0, 255, 63)], false, (t, p) => lib(() => Nayose.normalizeKana(t, p[0] as int))),
  'nayose_address': _Kind([_i(0, 255, 63)], false, (t, p) => lib(() => Nayose.normalizeAddress(t, p[0] as int))),
  'kanji': _Kind([], false, (t, p) => _nay(Nayose.standardKanji, t)),
  'phone': _Kind([], true, (t, p) => lib(() => PhoneNumbers.formatPhone(strip(t)))),
  'postal': _Kind([], true, (t, p) => lib(() => PhoneNumbers.formatPostalCode(strip(t)))),
  'cp932_safe': _Kind([], false, (t, p) => lib(() => Cp932.toCp932Safe(t))),
  'code_normalize': _Kind([], false, (t, p) => lib(() => CheckDigits.normalize(t))!),
  'concat': _Kind([const PSpec.str('')], false, null), // 複数の元の列をつなぐ（apply だけ）
};

/// 変換の種類の名前の一覧
List<String> kindNames() => _kinds.keys.toList()..sort();

/// 引数の並びを検査して、既定値を補った型つきの並びにする。誤りは !INVALID。
List<Object> normParams(String kind, List<String> params) {
  final k = _kinds[kind];
  if (k == null) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
  final spec = k.spec;
  if (params.length > spec.length) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
  final out = <Object>[];
  for (var i = 0; i < spec.length; i++) {
    final sp = spec[i];
    if (i < params.length) {
      final p = params[i];
      if (sp.type == 'int') {
        if (!isDig(p) || p.length > 9 || !(sp.lo <= int.parse(p) && int.parse(p) <= sp.hi)) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
        out.add(int.parse(p));
      } else if (sp.type == 'enum') {
        if (!sp.cands.contains(p)) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
        out.add(p);
      } else {
        if (p == '' && !sp.allowEmpty) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
        out.add(p);
      }
    } else {
      final d = sp.def;
      if (d == null) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
      out.add(d);
    }
  }
  if (kind == 'decimal' && (out[1] as int) > (out[0] as int)) throw invalid(null, '不正な値です', MigrateErrorCodes.badParam);
  return out;
}

String convertValue(String text, String kind, List<String> params) {
  final p = normParams(kind, params);
  final fn = _kinds[kind]!.fn;
  if (fn == null) throw invalid(null, '不正な値です', MigrateErrorCodes.concatNeedsTable);
  if (_kinds[kind]!.readsNumber && isBlank(text)) return '';
  surrogateFree(text);
  return fn(text, p);
}

class _Rule {
  final String name;
  final List<int> srcs;
  final String kind;
  final List<Object> params;
  _Rule(this.name, this.srcs, this.kind, this.params);
}

// ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
List<_Rule> _prepDefs(List<List<String>> defs, int ncols) {
  if (defs.length > maxCols) throw rangeError('範囲の外です', MigrateErrorCodes.tooManyRules);
  if (defs.isEmpty) throw invalid('defs:0', '不正な値です', MigrateErrorCodes.emptyDefs);
  final rules = <_Rule>[];
  for (var i = 1; i <= defs.length; i++) {
    final r = defs[i - 1];
    final w = 'defs:$i';
    if (r.length < 3) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefRow);
    final name = r[0], src = r[1], kind = r[2];
    if (!_kinds.containsKey(kind)) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefRow);
    final srcs = <int>[];
    if (src == '0') {
      if (kind != 'const') throw invalid(w, '不正な値です', MigrateErrorCodes.badDefRow);
    } else {
      final parts = src.split('+');
      if (parts.length > 1 && kind != 'concat') throw invalid(w, '不正な値です', MigrateErrorCodes.badDefRow);
      for (final p in parts) {
        if (!isDig(p) || p.length > 4 || p[0] == '0' || int.parse(p) > maxCols) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefSource);
        if (ncols != 0 && int.parse(p) > ncols) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefSource);
        srcs.add(int.parse(p));
      }
      if (parts.length > maxLen) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefSource);
    }
    if (kind == 'const' && src != '0' && srcs.length != 1) throw invalid(w, '不正な値です', MigrateErrorCodes.badDefRow);
    List<Object> params;
    try {
      params = normParams(kind, r.sublist(3));
    } catch (e) {
      if (isCatch(e)) throw invalid(w, '不正な値です', errorCodeOf(e)); // 引数の誤りの番号を引き継ぐ
      rethrow;
    }
    rules.add(_Rule(name, srcs, kind, params));
  }
  return rules;
}

String _applyRule(List<String> row, _Rule rule) {
  if (rule.kind == 'concat') {
    for (final c in rule.srcs) {
      surrogateFree(cell(row, c));
    }
    return rule.srcs.map((c) => cell(row, c)).join(rule.params[0] as String);
  }
  final text = rule.srcs.isNotEmpty ? cell(row, rule.srcs[0]) : '';
  final spec = _kinds[rule.kind]!;
  if (spec.readsNumber && isBlank(text)) return '';
  surrogateFree(text);
  return spec.fn!(text, rule.params);
}

List<List<String>> _convertTable(
    List<List<String>> table, List<_Rule> rules, int header, int onError, List<List<String>>? errs) {
  checkTable(table);
  final out = <List<String>>[];
  if (header != 0 && table.isNotEmpty) out.add([for (final r in rules) r.name]);
  for (var ri = 1; ri <= table.length; ri++) {
    final row = table[ri - 1];
    if (header != 0 && ri == 1) continue;
    final nw = <String>[];
    for (var k = 1; k <= rules.length; k++) {
      final rule = rules[k - 1];
      try {
        nw.add(_applyRule(row, rule));
      } catch (e) {
        if (!isCatch(e)) rethrow;
        if (errs != null) {
          final src = rule.srcs.isNotEmpty ? cell(row, rule.srcs[0]) : '';
          errs.add(['$ri', '$k', rule.name, codeOf(e), src]);
        }
        if (errs == null && onError == 0) throw at(e, '$ri:$k');
        if (onError == 2 && rule.srcs.isNotEmpty) {
          nw.add(cell(row, rule.srcs[0]));
        } else {
          nw.add('');
        }
      }
    }
    out.add(nw);
  }
  return out;
}

(int, int) _convOpts(String options) {
  final o = parseOpts(options, const ['header', 'on_error']);
  return (optInt(o, 'header', 0, 1, 0), optInt(o, 'on_error', 0, 2, 0));
}

// ---- 桁あふれ・文字数あふれの検出
const Map<String, int> _limitKinds = {'chars': 1, 'cp932': 1, 'utf8': 1, 'decimal': 2, 'int': 2};

List<(int, String, List<int>)> _prepLimits(List<List<String>> limits) {
  if (limits.length > maxCols) throw rangeError('範囲の外です', MigrateErrorCodes.tooManyRules);
  final out = <(int, String, List<int>)>[];
  for (var i = 1; i <= limits.length; i++) {
    final r = limits[i - 1];
    final w = 'limits:$i';
    if (r.length < 3 || !isDig(r[0]) || r[0].length > 4 || r[0][0] == '0' || int.parse(r[0]) > maxCols) throw invalid(w, '不正な値です', MigrateErrorCodes.badLimitRow);
    final k = r[1];
    if (!_limitKinds.containsKey(k) || r.length != 2 + _limitKinds[k]! || !r.skip(2).every((x) => isDig(x) && x.length <= 9)) {
      throw invalid(w, '不正な値です', MigrateErrorCodes.badLimitRow);
    }
    final a = [for (final x in r.skip(2)) int.parse(x)];
    if ((k == 'chars' || k == 'cp932' || k == 'utf8') && !(a[0] >= 1 && a[0] <= maxLen)) throw invalid(w, '不正な値です', MigrateErrorCodes.badLimitRow);
    if (k == 'decimal' && !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0])) throw invalid(w, '不正な値です', MigrateErrorCodes.badLimitRow);
    if (k == 'int' && !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1))) throw invalid(w, '不正な値です', MigrateErrorCodes.badLimitRow);
    out.add((int.parse(r[0]), k, a));
  }
  return out;
}

/// 変換の種類・定義の表による値・列・表の一括変換（関数 id `migrate.convert.*`）。
abstract final class MigrateConvert {
  /// 値を 1 つ、名前で選んだ変換にかける
  static String value(String text, String kind, List<String> params) {
    try {
      return _origValue(text, kind, params);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertValue, [text, kind, params]);
      rethrow;
    }
  }

  static String _origValue(String text, String kind, List<String> params) => convertValue(text, kind, params);

  /// 変換の種類の一覧
  static List<String> kinds() => kindNames();

  /// 表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する
  static List<List<String>> apply(List<List<String>> table, List<List<String>> defs, String options) {
    try {
      return _origApply(table, defs, options);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertApply, [null, defs, options]);
      rethrow;
    }
  }

  static List<List<String>> _origApply(List<List<String>> table, List<List<String>> defs, String options) {
    final (header, onError) = _convOpts(options);
    final rules = _prepDefs(defs, width(table));
    return _convertTable(table, rules, header, onError, null);
  }

  /// 変換の定義の誤りを調べる
  static int checkDefs(List<List<String>> defs, int ncols) {
    try {
      return _origCheckDefs(defs, ncols);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertCheckDefs, [defs, ncols]);
      rethrow;
    }
  }

  static int _origCheckDefs(List<List<String>> defs, int ncols) {
    if (ncols < 0) throw invalid(null, '不正な値です', MigrateErrorCodes.badArgument);
    return _prepDefs(defs, ncols).length;
  }

  /// 変換で誤りになったセルの一覧（移行の報告書の材料）
  static List<List<String>> errors(List<List<String>> table, List<List<String>> defs, String options) {
    try {
      return _origErrors(table, defs, options);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertErrors, [table, defs, options]);
      rethrow;
    }
  }

  static List<List<String>> _origErrors(List<List<String>> table, List<List<String>> defs, String options) {
    final (header, _) = _convOpts(options);
    final rules = _prepDefs(defs, width(table));
    final errs = <List<String>>[];
    _convertTable(table, rules, header, 1, errs);
    return errs;
  }

  /// 表の 1 列だけを変換する
  static List<List<String>> applyColumn(
      List<List<String>> table, int col, String kind, List<String> params, String options) {
    try {
      return _origApplyColumn(table, col, kind, params, options);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertApplyColumn, [null, col, kind, params, options]);
      rethrow;
    }
  }

  static List<List<String>> _origApplyColumn(
      List<List<String>> table, int col, String kind, List<String> params, String options) {
    final (header, onError) = _convOpts(options);
    needCol(col);
    normParams(kind, params);
    if (_kinds[kind]!.fn == null) throw invalid(null, '不正な値です', MigrateErrorCodes.concatNeedsTable);
    checkTable(table);
    final out = <List<String>>[];
    for (var ri = 1; ri <= table.length; ri++) {
      final row = List<String>.of(table[ri - 1]);
      if (!(header != 0 && ri == 1)) {
        final text = cell(row, col);
        String v;
        try {
          v = convertValue(text, kind, params);
        } catch (e) {
          if (!isCatch(e)) rethrow;
          if (onError == 0) throw at(e, '$ri:$col');
          v = onError == 2 ? text : '';
        }
        while (col > row.length) {
          row.add('');
        }
        row[col - 1] = v;
      }
      out.add(row);
    }
    return out;
  }

  /// 桁あふれ・文字数あふれのセルを探す
  static List<List<String>> findOverflow(List<List<String>> table, List<List<String>> limits, String options) {
    try {
      return _origFindOverflow(table, limits, options);
    } catch (lookErr) {
      lookAt(lookErr, MigrateErrorLook.convertFindOverflow, [null, limits, options]);
      rethrow;
    }
  }

  static List<List<String>> _origFindOverflow(List<List<String>> table, List<List<String>> limits, String options) {
    final o = parseOpts(options, const ['header']);
    final header = optInt(o, 'header', 0, 1, 0);
    final lim = _prepLimits(limits);
    checkTable(table);
    final out = <List<String>>[];
    for (var ri = 1; ri <= table.length; ri++) {
      final row = table[ri - 1];
      if (header != 0 && ri == 1) continue;
      for (final (col, k, a) in lim) {
        final t = cell(row, col);
        if (isBlank(t) && (k == 'decimal' || k == 'int')) continue;
        if (t == '' && (k == 'chars' || k == 'cp932' || k == 'utf8')) continue;
        if (k == 'chars' || k == 'cp932' || k == 'utf8') {
          final unit = const ['chars', 'cp932', 'utf8'].indexOf(k);
          int n;
          try {
            n = textLength(t, unit);
          } catch (e) {
            if (!isCatch(e)) rethrow;
            out.add(['$ri', '$col', k, '-', '${a[0]}']);
            continue;
          }
          if (n > a[0]) out.add(['$ri', '$col', k, '$n', '${a[0]}']);
        } else if (k == 'decimal') {
          try {
            MigrateValue.fitDecimal(t, a[0], a[1], 0); // 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
          } catch (e) {
            if (!isCatch(e)) rethrow;
            out.add(['$ri', '$col', k, t, '${a[0]},${a[1]}']);
          }
        } else {
          try {
            MigrateValue.fitInt(t, a[0], a[1] == 1);
          } catch (e) {
            if (!isCatch(e)) rethrow;
            out.add(['$ri', '$col', k, t, '${a[1] != 0 ? 's' : 'u'}${a[0]}']);
          }
        }
      }
    }
    return out;
  }
}
