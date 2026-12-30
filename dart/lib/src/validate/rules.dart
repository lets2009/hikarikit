// 検査の種類（規則）の一覧と、理由の番号・日本語、値 1 つの検査（仕様は 説明書_入力の検査モジュール.md）。
import '../bizcore/errors.dart';
import '../dates_text/date_text.dart';
import '../migrate/migrate_core.dart';
import '../number/check_digits.dart';
import '../number/phone_numbers.dart';
import 'value_check.dart';
import 'error_codes.dart';
import '../com_error_detail.dart';

const Map<int, String> reasons = {
  101: '必須項目が空です',
  111: '整数ではありません',
  112: '小数の形（桁数・小数点以下の桁数）が違います',
  113: '日付として読めません',
  114: '時刻として読めません',
  115: '年月として読めません',
  116: '真偽の値として読めません',
  117: '郵便番号の形ではありません',
  118: '電話番号として読めません',
  119: 'メールアドレスの形ではありません',
  120: '使えない文字が含まれています',
  121: 'CP932 で表せない文字が含まれています',
  131: '個人番号として正しくありません',
  132: '法人番号として正しくありません',
  133: '適格請求書発行事業者の登録番号として正しくありません',
  134: 'GTIN（JAN）として正しくありません',
  135: '検査数字（Luhn）が合いません',
  141: '長すぎます',
  142: '短すぎます',
  143: '長さが決まりと違います',
  151: '最小値より小さいです',
  152: '最大値より大きいです',
  153: '日付が早すぎます',
  154: '日付が遅すぎます',
  161: '形式（マスク）に合いません',
  162: '先頭が決まりと違います',
  163: '末尾が決まりと違います',
  171: '選べる値にありません',
  172: '使えない値です',
  181: '前の列が後の列より大きいです',
  182: '前の列が後の列以上です',
  183: '2 つの列が同じではありません',
  184: '2 つの列が同じです',
  185: '値を比べられません',
  186: '合計が各列の和と合いません',
  187: '合計が積と合いません',
  188: '条件の列が決まった値のとき、必須の列が空です',
  189: 'どの列も空です（どれか 1 つは必要）',
  191: '参照先にありません',
  201: '合計が明細の和と合いません',
  202: '明細に対応する合計がありません',
  203: '金額として読めません',
};

int? _lenOf(String v, int unit) {
  try {
    return textLength(v, unit);
  } catch (e) {
    if (!isCatch(e)) rethrow;
    return null;
  }
}

String? dateIso(String v) {
  try {
    return DateText.parseDate(strip(v)).toString();
  } catch (e) {
    if (!isCatch(e)) rethrow;
    return null;
  }
}

bool _boolOk(String v) {
  try {
    return parseBool(v) != null;
  } catch (e) {
    if (!isCatch(e)) rethrow;
    return false;
  }
}

int? _numCmp(String v, (BigInt, int) bound) {
  try {
    return decCmp(readNumber(v, 0), bound).sign;
  } catch (e) {
    if (!isCatch(e)) rethrow;
    return null;
  }
}

/// 規則の引数の仕様
class RS {
  final String type; // int | dec | date | mask | str | list
  final int lo, hi;
  final int? def;
  final bool allowEmpty;
  const RS(this.type, {this.lo = 0, this.hi = 0, this.def, this.allowEmpty = true});
}

RS _i(int lo, int hi, [int? d]) => RS('int', lo: lo, hi: hi, def: d);

class Rule {
  final List<RS> spec;
  final bool isList;
  final int code;
  final bool Function(String v, List<Object> p)? fn;
  const Rule(this.spec, this.code, this.fn, [this.isList = false]);
}

final Map<String, Rule> rules = {
  'required': const Rule([], 101, null),
  'int': Rule([], 111, (v, p) => ValueCheck.isInteger(v)),
  'decimal': Rule([_i(1, 38), _i(0, 38)], 112, (v, p) => ValueCheck.isDecimal(v, p[0] as int, p[1] as int)),
  'date': Rule([_i(0, 2, 0)], 113, (v, p) => ValueCheck.isDate(v, p[0] as int)),
  'time': Rule([_i(0, 2, 0)], 114, (v, p) => ValueCheck.isTime(v, p[0] as int)),
  'yearmonth': Rule([], 115, (v, p) => ValueCheck.isYearMonth(v)),
  'bool': Rule([], 116, (v, p) => _boolOk(v)),
  'postal': Rule([_i(0, 1, 0)], 117, (v, p) => ValueCheck.isPostal(v, p[0] as int)),
  'phone': Rule([], 118, (v, p) => PhoneNumbers.isValidPhone(v)),
  'email': Rule([_i(0, 1, 0)], 119, (v, p) => ValueCheck.isEmail(v, p[0] as int)),
  'charset': Rule([_i(1, 2047)], 120, (v, p) => ValueCheck.isCharset(v, p[0] as int)),
  'cp932': Rule([], 121, (v, p) => _lenOf(v, 1) != null),
  'mynumber': Rule([], 131, (v, p) => CheckDigits.isValidMyNumber(v)),
  'corpno': Rule([], 132, (v, p) => CheckDigits.isValidCorporateNumber(v)),
  'invoice': Rule([], 133, (v, p) => CheckDigits.isValidInvoiceNumber(v)),
  'gtin': Rule([], 134, (v, p) => CheckDigits.isValidGtin(v)),
  'luhn': Rule([], 135, (v, p) => CheckDigits.isValidLuhn(v)),
  'maxlen': Rule([_i(0, maxLen), _i(0, 2, 0)], 141, (v, p) {
    final n = _lenOf(v, p[1] as int);
    return n != null && n <= (p[0] as int);
  }),
  'minlen': Rule([_i(0, maxLen), _i(0, 2, 0)], 142, (v, p) {
    final n = _lenOf(v, p[1] as int);
    return n != null && n >= (p[0] as int);
  }),
  'len': Rule([_i(0, maxLen), _i(0, 2, 0)], 143, (v, p) => _lenOf(v, p[1] as int) == (p[0] as int)),
  'min': const Rule([RS('dec')], 151, null).withFn((v, p) {
    final c = _numCmp(v, p[0] as (BigInt, int));
    return c == 0 || c == 1;
  }),
  'max': const Rule([RS('dec')], 152, null).withFn((v, p) {
    final c = _numCmp(v, p[0] as (BigInt, int));
    return c == -1 || c == 0;
  }),
  'datemin': const Rule([RS('date')], 153, null).withFn((v, p) {
    final d = dateIso(v);
    return d != null && cmpStr(d, p[0] as String) >= 0;
  }),
  'datemax': const Rule([RS('date')], 154, null).withFn((v, p) {
    final d = dateIso(v);
    return d != null && cmpStr(d, p[0] as String) <= 0;
  }),
  'mask': const Rule([RS('mask')], 161, null).withFn((v, p) => ValueCheck.matchesMask(v, p[0] as String)),
  'prefix': const Rule([RS('str', allowEmpty: false)], 162, null).withFn((v, p) => v.startsWith(p[0] as String)),
  'suffix': const Rule([RS('str', allowEmpty: false)], 163, null).withFn((v, p) => v.endsWith(p[0] as String)),
  'in': const Rule([], 171, null, true).withFn((v, p) => p.contains(v)),
  'notin': const Rule([], 172, null, true).withFn((v, p) => !p.contains(v)),
};

extension on Rule {
  Rule withFn(bool Function(String v, List<Object> p) f) => Rule(spec, code, f, isList);
}

/// 規則の引数を検査して型つきの並びにする。
List<Object> normRuleParams(String kind, List<String> params) {
  final rule = rules[kind];
  if (rule == null) throw invalid(null, '不正な値です', ValidateErrorCodes.unknownRule);
  if (rule.isList) {
    if (params.isEmpty) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
    return List<Object>.of(params);
  }
  final spec = rule.spec;
  if (params.length > spec.length) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
  final out = <Object>[];
  for (var i = 0; i < spec.length; i++) {
    final sp = spec[i];
    if (i >= params.length) {
      if (sp.type == 'int' && sp.def != null) {
        out.add(sp.def!);
        continue;
      }
      throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
    }
    final p = params[i];
    if (sp.type == 'dec') {
      out.add(readNumber(p, 0));
    } else if (sp.type == 'date') {
      if (dateParts(p, '-') == null) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
      out.add(p);
    } else if (sp.type == 'mask') {
      maskParse(p);
      if (p == '') throw invalid(null, '不正な値です', ValidateErrorCodes.badMask);
      out.add(p);
    } else if (sp.type == 'int') {
      if (!isDig(p) || p.length > 9 || !(sp.lo <= int.parse(p) && int.parse(p) <= sp.hi)) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
      out.add(int.parse(p));
    } else {
      if (p == '' && !sp.allowEmpty) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
      out.add(p);
    }
  }
  if (kind == 'decimal' && (out[1] as int) > (out[0] as int)) throw invalid(null, '不正な値です', ValidateErrorCodes.badRuleParam);
  return out;
}

bool runRule(String kind, String v, List<Object> p) => rules[kind]!.fn!(v, p);

/// 列番号 → [(種類, 引数)]
Map<int, List<(String, List<Object>)>> prepRules(List<List<String>> rs) {
  if (rs.length > 10000) throw rangeError('範囲の外です', ValidateErrorCodes.tooManyRules);
  final cols = <int, List<(String, List<Object>)>>{};
  for (var i = 1; i <= rs.length; i++) {
    final r = rs[i - 1];
    final w = 'rules:$i';
    if (r.length < 2 || !isDig(r[0]) || r[0].length > 4 || r[0][0] == '0' || int.parse(r[0]) > maxCols) throw invalid(w, '不正な値です', ValidateErrorCodes.badRuleRow);
    List<Object> p;
    try {
      p = normRuleParams(r[1], r.sublist(2));
    } catch (e) {
      // !INVALID の誤りは番号を引き継ぐ。!RANGE・!PARSE（数の読み取り）は種類が変わるので、この行の番号にする
      if (isCatch(e)) throw invalid(w, '不正な値です', kindOf(e) == ErrorKind.invalid ? errorCodeOf(e) : ValidateErrorCodes.badRuleRow);
      rethrow;
    }
    cols.putIfAbsent(int.parse(r[0]), () => []).add((r[1], p));
  }
  return cols;
}

/// 検査の種類（規則）による値の検査と、検査の定義の確認（関数 id `validate.rule.*`）。
abstract final class RuleCheck {
  /// 理由の番号と日本語の一覧
  static List<List<String>> reasonList() {
    final ks = reasons.keys.toList()..sort();
    return [for (final k in ks) ['$k', reasons[k]!]];
  }

  /// 値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）
  static int checkValue(String text, String kind, List<String> params) {
    try {
      return _origCheckValue(text, kind, params);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.ruleCheckValue, [null, kind, params]);
      rethrow;
    }
  }

  static int _origCheckValue(String text, String kind, List<String> params) {
    final p = normRuleParams(kind, params);
    if (kind == 'required') return strip(text) == '' ? 101 : 0;
    if (strip(text) == '') return 0;
    bool ok;
    try {
      ok = runRule(kind, text, p);
    } catch (e) {
      if (!isCatch(e)) rethrow; // 各規則の関数が読み取りの失敗を自分で偽にするので、この例外は来ない // coverage:ignore-line
      ok = false;
    }
    return ok ? 0 : rules[kind]!.code;
  }

  /// 検査の定義の誤りを調べる
  static int checkRules(List<List<String>> rs) {
    try {
      return _origCheckRules(rs);
    } catch (lookErr) {
      lookAt(lookErr, ValidateErrorLook.ruleCheckRules, [rs]);
      rethrow;
    }
  }

  static int _origCheckRules(List<List<String>> rs) {
    prepRules(rs);
    return rs.length;
  }
}
