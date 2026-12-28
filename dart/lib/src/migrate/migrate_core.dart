// 移行・変換の共通の部品（migrate・codemap・reconcile_totals・delta・validate が使う内部のモジュール。公開 API ではない）。
//
// 数のゆれの読み取り（[readNumber]）・空と真偽のゆれ・全角半角のゆれの吸収・長さの数え方・spec（オプション）の読み取りの補助・表の補助。
// 浮動小数点は使わない。エラーは bizcore の [HikariKitError]（日付の部品のエラー [HikariKitDateException] はそのまま通す）。
import '../bizcore/errors.dart';
import '../bizcore/num.dart';
import '../bizcore/runner_support.dart' show wireError;
import '../bizcore/spec.dart';
import '../bizcore/table.dart';
import '../dates_calc/core.dart' show DateErrorKind, HikariKitDateException;
import '../text/cp932.dart';
import 'error_codes.dart';

const int maxRows = 2000000; // 表の行数
const int maxCols = 1000; // 列番号・定義の規則の数
const int maxLen = 1000000; // 長さ・幅・桁位置の引数
const int maxDigits = 38; // 小数の桁数の合計
const int maxScaleSum = 9; // 合計の小数点以下の桁数
const int maxList = 1000000; // 一覧の要素数
const String wsChars = ' \t\r\n　'; // 空白として扱う文字（前後を取る・空の判定）

/// このモジュールの例外か、日付の部品の例外か（実行役の取り決めで !RANGE などに書き直されるエラー）
bool isCatch(Object e) => e is HikariKitError || e is HikariKitDateException;

/// エラーの種類（日付の部品の例外も [ErrorKind] にする）
ErrorKind kindOf(Object e) {
  if (e is HikariKitError) return e.kind;
  final d = e as HikariKitDateException;
  switch (d.kind) {
    case DateErrorKind.range:
      return ErrorKind.range;
    case DateErrorKind.invalid:
      return ErrorKind.invalid;
    case DateErrorKind.parse:
      return ErrorKind.parse;
  }
}

/// エラーを実行役の書き方（`!INVALID@場所` など）にする。
String codeOf(Object e) => wireError(e)!.$1;

/// 表の where 番目（行:列）で起きたエラー e を、場所つきのエラーにする。
/// !RANGE は場所を付けない。!PARSE（欄の中身が読めない）は !INVALID@場所（場所 @ は !INVALID だけ）。
HikariKitError at(Object e, String where) {
  var kind = kindOf(e);
  var code = errorCodeOf(e);
  if (kind == ErrorKind.range) return HikariKitError(ErrorKind.range, '', null, code);
  // 種類が !INVALID に変わるので、元の番号（!PARSE の番号）は引き継げない（番号の種類は 1 つ）
  if (kind == ErrorKind.parse) {
    kind = ErrorKind.invalid;
    code = MigrateErrorCodes.cellUnreadable;
  }
  return HikariKitError(kind, '', where, code);
}

/// 例外のエラー番号（無ければ null）。どの例外の種類にも `errorCode` がある。
String? errorCodeOf(Object e) {
  try {
    return (e as dynamic).errorCode as String?;
  } catch (_) {
    return null;
  }
}

/// 既存のモジュールの関数を呼ぶ。そのモジュールの例外は !INVALID にする（日付・このモジュールの例外はそのまま）。
T lib<T>(T Function() f) {
  try {
    return f();
  } catch (e) {
    if (isCatch(e)) rethrow;
    if (e.runtimeType.toString().startsWith('HikariKit') || e is FormatException || e is ArgumentError) {
      throw invalid(null, '不正な値です', errorCodeOf(e));
    }
    rethrow;
  }
}

String foldWidth(String s) => fullwidthAsciiToHalf(s);

/// `名前=値;…`（bizcore の parseSpec と同じ決まり）。
Map<String, String> parseOpts(String spec, List<String> allowed, [List<String> required = const []]) =>
    parseSpec(spec, allowed, required);

/// spec の整数（`-?[0-9]+`・18 桁まで）。無ければ [d]。形・範囲の誤りは !INVALID@名前。
int optInt(Map<String, String> o, String name, int lo, int hi, int d) =>
    specInt(o, name, lo: lo, hi: hi, defaultValue: d);

/// `1,3,5` の列番号の並び（1〜1000・重なりなし）。無ければ null。誤りは !INVALID@名前。
List<int>? optCols(Map<String, String> o, String name, [int maxn = 100]) {
  final v = o[name];
  if (v == null) return null;
  return parseCols(v, name, maxn);
}

bool isDig(String s) => isAsciiDigits(s);

bool _isWsC(int c) => c == 0x20 || c == 0x09 || c == 0x0D || c == 0x0A || c == 0x3000;

String strip(String s) {
  final r = s.runes.toList();
  var a = 0, b = r.length;
  while (a < b && _isWsC(r[a])) {
    a++;
  }
  while (b > a && _isWsC(r[b - 1])) {
    b--;
  }
  return fromCps(r.sublist(a, b));
}

String asciiLower(String s) => String.fromCharCodes(s.runes.map((c) => (c >= 0x41 && c <= 0x5A) ? c + 32 : c));

String asciiUpper(String s) => String.fromCharCodes(s.runes.map((c) => (c >= 0x61 && c <= 0x7A) ? c - 32 : c));

/// 照合のためのキーのゆれの吸収。flags: 1 前後の空白を取る・2 全角の英数記号を半角に・4 英大文字を小文字に（この順に適用: 2 → 1 → 4）。
String foldKey(String s0, int flags) {
  var s = s0;
  if (flags & 2 != 0) s = foldWidth(s);
  if (flags & 1 != 0) s = strip(s);
  if (flags & 4 != 0) s = asciiLower(s);
  return s;
}

List<int> parseCols(String v, String where, [int maxn = 100]) {
  final parts = v.split(',');
  if (parts.length > maxn) throw invalid(where, '不正な値です', MigrateErrorCodes.badColumnList);
  final out = <int>[];
  for (final p in parts) {
    if (!isDig(p) || p.length > 4 || p[0] == '0') throw invalid(where, '不正な値です', MigrateErrorCodes.badColumnList);
    final n = int.parse(p);
    if (n < 1 || n > maxCols || out.contains(n)) throw invalid(where, '不正な値です', MigrateErrorCodes.badColumnList);
    out.add(n);
  }
  return out;
}

void checkTable(List<List<String>> t) {
  if (t.length > maxRows) throw rangeError('範囲の外です', MigrateErrorCodes.tooManyRows);
}

/// 1 始まりの列番号のセル。行が短ければ空。
String cell(List<String> row, int c) => c <= row.length ? row[c - 1] : '';

int width(List<List<String>> t) {
  var m = 0;
  for (final r in t) {
    if (r.length > m) m = r.length;
  }
  return m;
}

int needCol(int c) {
  if (c < 1) throw invalid(null, '不正な値です', MigrateErrorCodes.badColumnNumber);
  if (c > maxCols) throw rangeError('範囲の外です', MigrateErrorCodes.columnTooLarge);
  return c;
}

// ---------------------------------------------------------------- 10 進数（整数部 × 10^-scale の整数で持つ）
/// 数のゆれを読んで (符号つき整数, 小数点以下の桁数) にする。
///
/// 受ける形（前後の空白は無視。全角の数字・記号は半角と同じ）: `1234` `1,234`（3 桁区切りだけ）`12.50` `+5` `-5` `−5` `△5` `▲5`
/// `(1,234)` `¥1,234` `1,234円` `5-`（末尾のマイナス）`-¥5`。負の印は 1 つだけ。読めないと !PARSE、桁が 38 を超えると !RANGE。
/// mode 0 そのまま・1 整数だけ（小数点以下がすべて 0 なら落とす。0 以外があれば !INVALID）・2 小数点以下の末尾の 0 を落とす。
(BigInt, int) readNumber(String text, [int mode = 0]) {
  var s = foldWidth(text);
  s = s.replaceAll('－', '-').replaceAll('−', '-').replaceAll('￥', '¥').replaceAll('，', ',');
  s = strip(s);
  var neg = 0;
  if (s.length >= 2 && s.startsWith('(') && s.endsWith(')')) {
    neg += 1;
    s = strip(s.substring(1, s.length - 1));
  }
  if (s.startsWith('△') || s.startsWith('▲')) {
    neg += 1;
    s = strip(s.substring(1));
  }
  if (s.startsWith('+') || s.startsWith('-')) {
    if (s[0] == '-') neg += 1;
    s = strip(s.substring(1));
  }
  if (s.startsWith('¥')) {
    s = strip(s.substring(1));
    if (s.startsWith('+') || s.startsWith('-')) {
      if (s[0] == '-') neg += 1;
      s = strip(s.substring(1));
    }
  }
  if (s.endsWith('円')) s = strip(s.substring(0, s.length - 1));
  if (s.endsWith('-')) {
    neg += 1;
    s = strip(s.substring(0, s.length - 1));
  }
  if (neg > 1 || s == '') throw parseError('読み取れません', null, MigrateErrorCodes.numberUnreadable);
  String ip, fp;
  final dot = s.indexOf('.');
  if (dot >= 0) {
    ip = s.substring(0, dot);
    fp = s.substring(dot + 1);
    if (!isDig(fp)) throw parseError('読み取れません', null, MigrateErrorCodes.numberUnreadable);
  } else {
    ip = s;
    fp = '';
  }
  if (ip.contains(',')) {
    final g = ip.split(',');
    if (!(g[0].isNotEmpty && g[0].length <= 3 && g.skip(1).every((x) => x.length == 3) && g.every(isDig))) {
      throw parseError('読み取れません', null, MigrateErrorCodes.numberUnreadable);
    }
    ip = g.join();
  }
  if (!isDig(ip)) throw parseError('読み取れません', null, MigrateErrorCodes.numberUnreadable);
  ip = ip.replaceFirst(RegExp(r'^0+'), '');
  if (ip.isEmpty) ip = '0';
  if (mode == 2) {
    fp = fp.replaceFirst(RegExp(r'0+$'), '');
  } else if (mode == 1) {
    if (fp.replaceAll('0', '') != '') throw invalid(null, '不正な値です', MigrateErrorCodes.notWholeNumber);
    fp = '';
  }
  if ((ip == '0' ? 0 : ip.length) + fp.length > maxDigits) throw rangeError('範囲の外です', MigrateErrorCodes.numberTooLong); // 整数部が 0 だけなら 0 桁と数える
  final v = BigInt.parse(ip + fp);
  return (neg != 0 && v != BigInt.zero ? -v : v, fp.length);
}

String fmtDec(BigInt v, int scale) {
  final a = v.abs();
  final s = a.toString().padLeft(scale + 1, '0');
  final body = scale == 0 ? s : '${s.substring(0, s.length - scale)}.${s.substring(s.length - scale)}';
  return v.isNegative ? '-$body' : body;
}

BigInt rescale(BigInt v, int s, int newScale, int mode) {
  if (newScale >= s) return v * bigTenPow(newScale - s);
  return bigRoundDiv(v, bigTenPow(s - newScale), mode);
}

int ndigits(BigInt v) => v.abs().toString().length;

int decCmp((BigInt, int) a, (BigInt, int) b) {
  final s = a.$2 > b.$2 ? a.$2 : b.$2;
  final x = a.$1 * bigTenPow(s - a.$2), y = b.$1 * bigTenPow(s - b.$2);
  return x.compareTo(y);
}

// ---------------------------------------------------------------- 空・真偽のゆれ
const List<String> blankTokens = ['', 'null', 'nil', 'n/a', '-', '--', '\\n'];
const List<String> trueTokens = [
  '1', 'y', 'yes', 'true', 't', 'on', '有', '有り', 'あり', '○', '〇', '◯', '◎', 'はい', '要', '真',
];
const List<String> falseTokens = ['0', 'n', 'no', 'false', 'f', 'off', '無', '無し', 'なし', '×', '✕', 'いいえ', '不要', '偽'];

String _tok(String s) => asciiLower(strip(foldWidth(s)));

bool isBlank(String text) => blankTokens.contains(_tok(text));

bool? parseBool(String text) {
  final t = _tok(text);
  if (blankTokens.contains(t)) return null;
  if (trueTokens.contains(t)) return true;
  if (falseTokens.contains(t)) return false;
  throw invalid(null, '不正な値です', MigrateErrorCodes.badBool);
}

// ---------------------------------------------------------------- 長さ・文字
int charLen(int o, int unit) {
  if (unit == 0) return 1;
  if (unit == 2) return o < 0x80 ? 1 : (o < 0x800 ? 2 : (o < 0x10000 ? 3 : 4));
  if (!Cp932.isCp932Char(o)) throw invalid(null, '不正な値です', MigrateErrorCodes.charNotCp932);
  return (o <= 0x7F || (o >= 0xFF61 && o <= 0xFF9F)) ? 1 : 2;
}

int textLength(String s, int unit) {
  var t = 0;
  for (final c in s.runes) {
    t += charLen(c, unit);
  }
  return t;
}

void surrogateFree(String s) {
  for (final c in s.runes) {
    if (c >= 0xD800 && c <= 0xDFFF) throw invalid(null, '不正な値です', MigrateErrorCodes.surrogateChar);
  }
}

/// (整数, 桁数) の並びの合計。桁数は最大の桁数にそろえる。桁数が 9 を超えると !RANGE。
/// [check] なら合計（桁をそろえた整数）が 64 ビット符号つき整数の範囲（±(2^63−1)）に入らないとき !RANGE。
/// check でない（等しいかを調べるだけの）ときは大きさを見ない。
(BigInt, int) sumScaled(List<(BigInt, int)> vals, [bool check = true]) {
  var sc = 0;
  for (final v in vals) {
    if (v.$2 > sc) sc = v.$2;
  }
  if (sc > maxScaleSum) throw rangeError('範囲の外です', MigrateErrorCodes.scaleTooLarge);
  var total = BigInt.zero;
  for (final (v, s) in vals) {
    total += v * bigTenPow(sc - s);
  }
  if (check && total.abs() > bigInt64Max) throw rangeError('範囲の外です', MigrateErrorCodes.sumOutOfRange);
  return (total, sc);
}

/// 変換・検査の種類の引数の仕様: int 整数（下・上・既定）・str 文字列（空を許す）・strn 文字列（空は不可）・enum 候補から選ぶ
class PSpec {
  final String type; // 'int' | 'str' | 'enum'
  final int lo, hi;
  final Object? def; // 既定（null は必須）
  final bool allowEmpty;
  final List<String> cands;
  const PSpec.int_(this.lo, this.hi, [int? d])
      : type = 'int',
        def = d,
        allowEmpty = true,
        cands = const [];
  const PSpec.str(String? d)
      : type = 'str',
        lo = 0,
        hi = 0,
        def = d,
        allowEmpty = true,
        cands = const [];
  const PSpec.strn(String? d)
      : type = 'str',
        lo = 0,
        hi = 0,
        def = d,
        allowEmpty = false,
        cands = const [];
  const PSpec.enum_(this.cands, String d)
      : type = 'enum',
        lo = 0,
        hi = 0,
        def = d,
        allowEmpty = true;
}

/// 文字列の大小（コードポイントの順。Python の `<` と同じ。UTF-16 の順ではない）
int cmpStr(String a, String b) {
  var sa = false;
  for (final c in a.codeUnits) {
    if (c >= 0xD800 && c <= 0xDFFF) {
      sa = true;
      break;
    }
  }
  var sb = false;
  for (final c in b.codeUnits) {
    if (c >= 0xD800 && c <= 0xDFFF) {
      sb = true;
      break;
    }
  }
  if (!sa && !sb) return a.compareTo(b);
  final x = a.runes.toList(), y = b.runes.toList();
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    if (x[i] != y[i]) return x[i].compareTo(y[i]);
  }
  return x.length.compareTo(y.length);
}

/// 文字列の組（タプル）の大小
int cmpKey(List<String> a, List<String> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final c = cmpStr(a[i], b[i]);
    if (c != 0) return c;
  }
  return a.length.compareTo(b.length);
}

/// 文字列の一覧の等しさ
bool eqKey(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// 見出しを除いた (行番号, 行) の並び（行番号は 1 始まり）
List<(int, List<String>)> dataRows(List<List<String>> table, int header) {
  checkTable(table);
  return [
    for (var i = 1; i <= table.length; i++)
      if (!(header != 0 && i == 1)) (i, table[i - 1])
  ];
}
