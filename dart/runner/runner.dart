// JP Hikari Kit Dart 版の実行役（ランナー）。取り決めは docs/runner-protocol.md。
//
// 標準入力から 1 行ずつ「関数の id<TAB>引数…」を受け取り、1 行ずつ「OK<TAB>値」か
// 「ERR<TAB>!エラー<TAB>メッセージ」を返す。Dart の標準ライブラリだけを使う。
//
// 関数の表はモジュールごとの lib/src/<モジュール>/runner_<モジュール>.dart にあり、
// 下の「// module:名前」の行は、組み立てでそのモジュールを外すとき、行ごと取り除かれる。
// 選ばれていないモジュールの関数は表に入らないので !PROTOCOL で断る。
//
// ビルド: sh runner/build.sh（build/hikarikit-runner ができる）。
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hikarikit/src/com_error_codes.dart' show ComErrorCodes;
import 'package:hikarikit/src/dates/runner_dates.dart' show datesFunctions; // module:dates
import 'package:hikarikit/src/dates_calc/runner_dates_calc.dart' show datesCalcFunctions; // module:dates_calc
import 'package:hikarikit/src/dates_calendar/runner_dates_calendar.dart' show datesCalendarFunctions; // module:dates_calendar
import 'package:hikarikit/src/dates_text/runner_dates_text.dart' show datesTextFunctions; // module:dates_text
import 'package:hikarikit/src/money/runner_money.dart' show moneyFunctions; // module:money
import 'package:hikarikit/src/doitsu/runner_doitsu.dart' show doitsuFunctions; // module:doitsu
import 'package:hikarikit/src/nayose/runner_nayose.dart' show nayoseFunctions; // module:nayose
import 'package:hikarikit/src/number/runner_number.dart' show numberFunctions; // module:number
import 'package:hikarikit/src/tsugo/runner_tsugo.dart' show tsugoFunctions; // module:tsugo
import 'package:hikarikit/src/text/runner_text.dart' show textFunctions; // module:text
import 'package:hikarikit/src/aggregate/runner_aggregate.dart' show aggregateFunctions; // module:aggregate
import 'package:hikarikit/src/report/runner_report.dart' show reportFunctions; // module:report
import 'package:hikarikit/src/hiercode/runner_hiercode.dart' show hiercodeFunctions; // module:hiercode
import 'package:hikarikit/src/tree/runner_tree.dart' show treeFunctions; // module:tree
import 'package:hikarikit/src/ratio/runner_ratio.dart' show ratioFunctions; // module:ratio
import 'package:hikarikit/src/ranking/runner_ranking.dart' show rankingFunctions; // module:ranking
import 'package:hikarikit/src/stats/runner_stats.dart' show statsFunctions; // module:stats
import 'package:hikarikit/src/time/runner_time.dart' show timeFunctions; // module:time
import 'package:hikarikit/src/dates_terms/runner_dates_terms.dart' show datesTermsFunctions; // module:dates_terms
import 'package:hikarikit/src/encoding/runner_encoding.dart' show encodingFunctions; // module:encoding
import 'package:hikarikit/src/text_check/runner_text_check.dart' show textCheckFunctions; // module:text_check
import 'package:hikarikit/src/fixed/runner_fixed.dart' show fixedFunctions; // module:fixed
import 'package:hikarikit/src/csv/runner_csv.dart' show csvFunctions; // module:csv
import 'package:hikarikit/src/numtext/runner_numtext.dart' show numtextFunctions; // module:numtext
import 'package:hikarikit/src/allocate/runner_allocate.dart' show allocateFunctions; // module:allocate
import 'package:hikarikit/src/decimal_format/runner_decimal_format.dart' show decimalFormatFunctions; // module:decimal_format
import 'package:hikarikit/src/migrate/runner_migrate.dart' show migrateFunctions; // module:migrate
import 'package:hikarikit/src/codemap/runner_codemap.dart' show codemapFunctions; // module:codemap
import 'package:hikarikit/src/reconcile_totals/runner_reconcile_totals.dart' show reconcileTotalsFunctions; // module:reconcile_totals
import 'package:hikarikit/src/delta/runner_delta.dart' show deltaFunctions; // module:delta
import 'package:hikarikit/src/validate/runner_validate.dart' show validateFunctions; // module:validate

/// 関数の表の 1 件: (引数の型の並び（空白区切り・末尾 ? は省略可）, 戻り値の型, 呼び出し)。
typedef RunnerFn = (String, String, Object? Function(List<Object?>));

const String version = '1.0.0';
const String nullText = '!NULL';

/// 関数の表のモジュールごとの供給元（モジュールを外すと、その行が無くなる）。
final List<Map<String, RunnerFn> Function()> loaders = [
  datesFunctions, // module:dates
  textFunctions, // module:text
  numberFunctions, // module:number
  moneyFunctions, // module:money
  nayoseFunctions, // module:nayose
  tsugoFunctions, // module:tsugo
  doitsuFunctions, // module:doitsu
  datesCalcFunctions, // module:dates_calc
  datesTextFunctions, // module:dates_text
  datesCalendarFunctions, // module:dates_calendar
  aggregateFunctions, // module:aggregate
  reportFunctions, // module:report
  hiercodeFunctions, // module:hiercode
  treeFunctions, // module:tree
  ratioFunctions, // module:ratio
  rankingFunctions, // module:ranking
  statsFunctions, // module:stats
  timeFunctions, // module:time
  datesTermsFunctions, // module:dates_terms
  encodingFunctions, // module:encoding
  textCheckFunctions, // module:text_check
  fixedFunctions, // module:fixed
  csvFunctions, // module:csv
  numtextFunctions, // module:numtext
  allocateFunctions, // module:allocate
  decimalFormatFunctions, // module:decimal_format
  migrateFunctions, // module:migrate
  codemapFunctions, // module:codemap
  reconcileTotalsFunctions, // module:reconcile_totals
  deltaFunctions, // module:delta
  validateFunctions, // module:validate
];

class ProtocolError implements Exception {
  final String message;
  ProtocolError(this.message);
}

// ---------------------------------------------------------------------------
// 値の読み書き（docs/runner-protocol.md「値の書き方」）
// ---------------------------------------------------------------------------

String unescape(String s) {
  if (!s.contains('\\')) return s;
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '\\' && i + 1 < s.length && 'tnr\\'.contains(s[i + 1])) {
      out.write(const {'t': '\t', 'n': '\n', 'r': '\r', '\\': '\\'}[s[i + 1]]);
      i += 2;
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

String escape(String s) =>
    s.replaceAll('\\', '\\\\').replaceAll('\t', '\\t').replaceAll('\n', '\\n').replaceAll('\r', '\\r');

/// 表・リスト用: 「\」で始まる 2 文字を 1 つとして区切る（要素の「\」はまだ外さない）。
List<String> splitUnescaped(String s, String sep) {
  final parts = <String>[];
  final cur = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '\\' && i + 1 < s.length) {
      cur.write(s.substring(i, i + 2));
      i += 2;
    } else if (c == sep) {
      parts.add(cur.toString());
      cur.clear();
      i++;
    } else {
      cur.write(c);
      i++;
    }
  }
  parts.add(cur.toString());
  return parts;
}

String cellUnescape(String s) {
  final out = StringBuffer();
  var i = 0;
  while (i < s.length) {
    final c = s[i];
    if (c == '\\' && i + 1 < s.length && ';|\\tnr'.contains(s[i + 1])) {
      out.write(const {';': ';', '|': '|', '\\': '\\', 't': '\t', 'n': '\n', 'r': '\r'}[s[i + 1]]);
      i += 2;
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

String cellEscape(String s) {
  // 特別な文字が無ければそのまま（大きな表で 1 セルごとに 6 回置き換えるのを避ける）
  var plain = true;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c == 0x5C || c == 0x3B || c == 0x7C || c == 0x09 || c == 0x0A || c == 0x0D) {
      plain = false;
      break;
    }
  }
  return plain ? s : _cellEscapeSlow(s);
}

String _cellEscapeSlow(String s) => s
    .replaceAll('\\', '\\\\')
    .replaceAll(';', '\\;')
    .replaceAll('|', '\\|')
    .replaceAll('\t', '\\t')
    .replaceAll('\n', '\\n')
    .replaceAll('\r', '\\r');

List<List<String>> parseTable(String s) {
  if (s.isEmpty) return [];
  return [
    for (final r in splitUnescaped(s, ';')) [for (final c in splitUnescaped(r, '|')) cellUnescape(c)]
  ];
}

String formatTable(List<List<Object?>> rows) =>
    rows.map((r) => r.map((c) => cellEscape('$c')).join('|')).join(';');

final RegExp _dateRe = RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$');
final RegExp _intRe = RegExp(r'^-?[0-9]+$');

/// 16 進（偶数桁・小文字だけ。大文字・空白は !PROTOCOL）か。正規表現のグループ繰り返しは大きな入力でスタックを使い切るため、1 文字ずつ見る
bool _isHex(String s) {
  if (s.length % 2 != 0) return false;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (!((c >= 48 && c <= 57) || (c >= 97 && c <= 102))) return false;
  }
  return true;
}

bool _validDate(String s) {
  final y = int.parse(s.substring(0, 4));
  final m = int.parse(s.substring(5, 7));
  final d = int.parse(s.substring(8, 10));
  if (y < 1 || m < 1 || m > 12 || d < 1) return false;
  final leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
  const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  return d <= (m == 2 && leap ? 29 : days[m - 1]);
}

/// 型 t（int long string bool date enum bytes table list:型）の文字列を値にする。
/// 値は int・String（string と date）・bool・Uint8List（bytes）・List<List<String>>（table）・List（list）。
Object parseValue(String t, String s) {
  if (t.startsWith('list:')) {
    if (s.isEmpty) return <Object>[];
    return [for (final x in splitUnescaped(s, '|')) parseValue(t.substring(5), cellUnescape(x))];
  }
  switch (t) {
    case 'int':
    case 'long':
    case 'enum':
      final v = _intRe.hasMatch(s) ? int.tryParse(s) : null;
      if (v == null) throw ProtocolError('整数ではありません: $s'); // 64 ビットに入らない値も null
      // int・enum は 32 ビット、long は 64 ビットの符号付き整数に入る値だけを受ける
      if (t != 'long' && (v < -2147483648 || v > 2147483647)) {
        throw ProtocolError('整数の範囲を超えています: $s');
      }
      return v;
    case 'string':
      return unescape(s);
    case 'bool':
      if (s != 'true' && s != 'false') throw ProtocolError('true / false ではありません: $s');
      return s == 'true';
    case 'date':
      if (!_dateRe.hasMatch(s)) throw ProtocolError('日付（YYYY-MM-DD）ではありません: $s');
      // 形は合うが存在しない日（2100-02-29・0000-01-01）は、その言語の「不正な日付」のエラー（!INVALID）
      if (!_validDate(s)) throw ('!INVALID', '[${ComErrorCodes.noSuchDate}] 存在しない日付です: $s');
      return s;
    case 'bytes':
      if (!_isHex(s)) throw ProtocolError('16 進ではありません');
      final b = Uint8List(s.length ~/ 2);
      int nib(int c) => c <= 57 ? c - 48 : c - 87;
      for (var i = 0; i < b.length; i++) {
        b[i] = (nib(s.codeUnitAt(2 * i)) << 4) | nib(s.codeUnitAt(2 * i + 1));
      }
      return b;
    case 'table':
      return parseTable(s);
  }
  throw ProtocolError('知らない型: $t');
}

String formatValue(String t, Object? v) {
  if (v == null) return nullText;
  if (t.startsWith('list:')) {
    return (v as List).map((x) => formatValue(t.substring(5), x)).join('|');
  }
  switch (t) {
    case 'int':
    case 'long':
    case 'enum':
      return '$v';
    case 'string':
      return escape(v as String);
    case 'bool':
      return (v as bool) ? 'true' : 'false';
    case 'date':
      return '$v';
    case 'bytes':
      return (v as List<int>).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    case 'table':
      return formatTable(v as List<List<Object?>>);
  }
  throw ProtocolError('知らない型: $t');
}

// ---------------------------------------------------------------------------
// 1 行の処理
// ---------------------------------------------------------------------------

String oneLine(Object s) => '$s'.replaceAll('\t', ' ').replaceAll('\r', ' ').replaceAll('\n', ' ');

/// 返す 1 行（改行なし）を返す。null は終了。
String? handle(String line, Map<String, RunnerFn> funcs) {
  if (line == '!quit') return null;
  if (line == '!hello') return 'OK\thikarikit-runner\tdart\t$version\t${funcs.length}';
  if (line == '!list') return 'OK\t${(funcs.keys.toList()..sort()).join('|')}';
  final fields = line.split('\t');
  final fn = funcs[fields[0]];
  if (fn == null) return 'ERR\t!PROTOCOL\t${oneLine('この実行役にない関数です: ${fields[0]}')}';
  final types = fn.$1.isEmpty ? <String>[] : fn.$1.split(' '); // 引数の無い関数は型の並びが空
  final raw = fields.sublist(1);
  var required = 0;
  for (var i = 0; i < types.length; i++) {
    if (!types[i].endsWith('?')) required = i + 1;
  }
  if (raw.length < required || raw.length > types.length) {
    return 'ERR\t!PROTOCOL\t${oneLine('引数の数が違います（$required〜${types.length} 個。受け取ったのは ${raw.length} 個）')}';
  }
  final args = <Object?>[];
  try {
    for (var i = 0; i < types.length; i++) {
      final optional = types[i].endsWith('?');
      final t = optional ? types[i].substring(0, types[i].length - 1) : types[i];
      if (i >= raw.length || raw[i] == nullText) {
        if (!optional) throw ProtocolError('${i + 1} 番目の引数は省略できません');
        args.add(null);
      } else {
        args.add(parseValue(t, raw[i]));
      }
    }
  } on ProtocolError catch (e) {
    return 'ERR\t!PROTOCOL\t${oneLine(e.message)}';
  } on (String, String) catch (e) {
    return 'ERR\t${oneLine(e.$1)}\t${oneLine(e.$2)}';
  }
  try {
    return 'OK\t${formatValue(fn.$2, fn.$3(args))}';
  } on ProtocolError catch (e) {
    return 'ERR\t!PROTOCOL\t${oneLine(e.message)}';
  } on (String, String) catch (e) {
    // モジュール側が (エラーの書き方, メッセージ) の組で投げる
    return 'ERR\t${oneLine(e.$1)}\t${oneLine(e.$2)}';
  } on FormatException catch (e) {
    return 'ERR\t!INVALID\t${oneLine(e.message)}';
  } catch (e) {
    return 'ERR\t!INTERNAL\t${oneLine('${e.runtimeType}: $e')}';
  }
}

/// 1 行（LF は含めない。CR は残す。Python の実行役と同じ）を処理して、返す 1 行を書く。終了の命令なら true。
/// `stdin.readLineSync` は 1 バイトずつシステムコールを呼んで、大きな行（数十 MB の 16 進）で極端に遅いので、
/// 標準入力を塊で受け取って自前で行に分ける（各行の長さに比例する時間で済む）。
Future<bool> _serve(Uint8List raw, Map<String, RunnerFn> funcs) async {
  const codec = Utf8Codec(allowMalformed: true);
  final line = codec.decode(raw);
  String? out;
  try {
    out = handle(line, funcs);
  } catch (e) {
    out = 'ERR\t!INTERNAL\t${oneLine('${e.runtimeType}: $e')}';
  }
  if (out == null) return true;
  stdout.add(utf8.encode('$out\n'));
  await stdout.flush();
  return false;
}

Uint8List _join(List<Uint8List> parts, int total) {
  if (parts.length == 1) return parts[0];
  final b = Uint8List(total);
  var at = 0;
  for (final p in parts) {
    b.setRange(at, at + p.length, p);
    at += p.length;
  }
  return b;
}

Future<void> main() async {
  final funcs = <String, RunnerFn>{};
  for (final load in loaders) {
    funcs.addAll(load());
  }
  final pending = <Uint8List>[]; // まだ行の終わりが来ていない前の塊
  var pendingLen = 0;
  await for (final chunk0 in stdin) {
    final chunk = chunk0 is Uint8List ? chunk0 : Uint8List.fromList(chunk0);
    var start = 0;
    while (true) {
      final nl = chunk.indexOf(0x0A, start);
      if (nl < 0) break;
      final part = Uint8List.sublistView(chunk, start, nl);
      final raw = pending.isEmpty ? part : _join([...pending, part], pendingLen + part.length);
      pending.clear();
      pendingLen = 0;
      start = nl + 1;
      if (await _serve(raw, funcs)) return;
    }
    if (start < chunk.length) {
      final rest = Uint8List.sublistView(chunk, start);
      pending.add(Uint8List.fromList(rest)); // 呼び出し側が塊を使い回しても壊れないよう写す
      pendingLen += rest.length;
    }
  }
  if (pending.isNotEmpty) {
    await _serve(_join(pending, pendingLen), funcs); // 最後の行に LF が無いとき
  }
}
