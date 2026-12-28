// spec（`名前=値;名前=値`）の読み取り。拡充の新しいモジュールはすべてこの決まりで読む（docs/porting-guide-4.md §3）。
//
// 決まり:
//   - 空の文字列は空の指定。要素は `;` で区切る。空の要素（`;;`・末尾の `;`）は読み飛ばす。空白は取り除かない（値の一部）。
//   - `=` の無い要素・名前が空の要素は !INVALID@spec。
//   - 知らない名前・同じ名前が 2 回は !INVALID@名前。
//   - 値の誤り（数の形・範囲）・必須の名前が無いときは !INVALID@名前。
//   - 数は ASCII の数字だけ（`-?[0-9]+`・18 桁まで。小数は `-?[0-9]+(\.[0-9]+)?`）。
import 'errors.dart';
import 'num.dart';
import 'error_codes.dart';

/// spec を {名前: 値の文字列} にする（名前の並びは書いた順）。
Map<String, String> parseSpec(String text, Iterable<String> allowed, [Iterable<String> required = const [], String where = 'spec']) {
  final allow = allowed is Set<String> ? allowed : allowed.toSet();
  final out = <String, String>{};
  if (text.isNotEmpty) {
    for (final part in text.split(';')) {
      if (part.isEmpty) continue;
      final eq = part.indexOf('=');
      if (eq < 0 || eq == 0) throw invalid(where, 'spec の書き方が不正です', BizcoreErrorCodes.specSyntax);
      final name = part.substring(0, eq);
      if (!allow.contains(name) || out.containsKey(name)) throw invalid(name, 'spec の名前が不正です', BizcoreErrorCodes.specUnknownName);
      out[name] = part.substring(eq + 1);
    }
  }
  for (final name in required) {
    if (!out.containsKey(name)) throw invalid(name, 'spec に必要な名前がありません', BizcoreErrorCodes.specMissingName);
  }
  return out;
}

/// spec の整数。無ければ [defaultValue]（無ければ !INVALID@名前）。形・範囲の誤りは !INVALID@名前
/// （[rangeIsError] なら hi を超えたときだけ !RANGE）。
int specInt(Map<String, String> spec, String name, {int? lo, int? hi, int? defaultValue, bool rangeIsError = false}) {
  final v = spec[name];
  if (v == null) {
    if (defaultValue == null) throw invalid(name, 'spec に必要な名前がありません', BizcoreErrorCodes.specMissingName);
    return defaultValue;
  }
  return parseAsciiInt(v, lo: lo, hi: hi, where: name, rangeIsError: rangeIsError);
}
