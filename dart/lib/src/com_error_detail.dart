// エラーの文に「どの引数が、どんな値だったか」を足す部品（内部用。公開しない）。
// 公開の関数の出入口の catch で `lookAt(e, XxxErrorLook.…, [引数…]); rethrow;` と呼ぶ。エラーが起きないときは何も動かない。
// 金額・日付・文字列は個人情報になり得るので、値は書かず形（負の数・16 桁の数・12 文字 など）だけを書く。区分の番号・日数・桁数・年などは値を書く。
// 指定の書き方は tools/error_look.py、書く形は docs/error-detail.md、手本は python/hikarikit/com_error_detail.py。
//
// どの分野の型も参照しない（製品は選んだ分野だけのソースで組み立てるため）。例外の欄（errorCode・message・where）は実行時に調べる。
import 'dart:typed_data';

/// 例外ごとの「（引数 …）」の文（内部用）。例外の message が末尾に足して返す。
final Expando<String> lookTail = Expando<String>();

/// 日付の引数に付ける印（形は「日付」）
final class _LookDate {
  const _LookDate();
}

const Object _date = _LookDate();

/// バイト列の引数に付ける印（形は「N バイト」）
final class _LookBytes {
  final int length;
  const _LookBytes(this.length);
}

/// 日付の引数の値を、形を書くための印に替える（値なしはそのまま）
Object? lookDate(Object? v) => v == null ? null : _date;

/// バイト列（`List<int>`）の引数の値を、形を書くための印に替える（値なしはそのまま）
Object? lookBytes(List<int>? v) => v == null ? null : _LookBytes(v.length);

String _shape(Object? value, bool show) {
  if (value == null) return '値なし';
  if (value is bool) return show ? '$value' : '値';
  if (value is int || value is BigInt) {
    final s = value.toString();
    if (show) return s;
    if (s.startsWith('-')) return '負の数';
    if (s == '0') return '0';
    return '${s.length} 桁の数';
  }
  if (value is String) return value.isEmpty ? '空の文字列' : '${value.runes.length} 文字'; // コードポイントで数える
  if (value is Uint8List) return '${value.length} バイト';
  if (value is _LookBytes) return '${value.length} バイト';
  if (value is _LookDate) return '日付';
  if (value is List) return '${value.length} 件';
  if (value is Map) return '${value.length} 件';
  return '値';
}

String _trimEnd(String s, String chars) {
  var n = s.length;
  while (n > 0 && chars.contains(s[n - 1])) {
    n--;
  }
  return s.substring(0, n);
}

String _detail(String spec, String code, List<Object?> args, Object? where) {
  final bar = spec.indexOf('|');
  final head = spec.substring(0, bar);
  String? at;
  for (final x in spec.substring(bar + 1).split(' ')) {
    final eq = x.indexOf('=');
    if (x.substring(0, eq) == code) at = x.substring(eq + 1);
  }
  if (at == null) return '';
  final names = head.split(',');
  var idx = [for (final x in at.split('.')) int.parse(x)];
  if (where is String) {
    final w = where.split(':')[0];
    final one = [for (final i in idx) if (_trimEnd(names[i], '=-') == w) i];
    if (one.isNotEmpty) idx = one;
  }
  final out = <String>[];
  for (final i in idx) {
    final n = names[i];
    final last = n[n.length - 1];
    out.add(last == '-' ? n.substring(0, n.length - 1) : '${_trimEnd(n, '=')}: ${_shape(i < args.length ? args[i] : null, last == '=')}');
  }
  return '（引数 ${out.join('、')}）';
}

/// 公開の関数の catch から呼ぶ。番号の付いたエラーなら、文（message）の末尾に見る引数を足す（既にあれば書き直す）。呼んだあとは同じ例外を `rethrow` する。
/// 中で別の公開の関数を呼んでいても、いちばん外側（利用者が呼んだ関数）の引数で書き直す。
void lookAt(Object e, String spec, List<Object?> args) {
  final d = e as dynamic;
  final String code;
  Object? where;
  try {
    final c = d.errorCode;
    final m = d.message;
    if (c is! String || m is! String) return;
    code = c;
  } catch (_) {
    return;
  }
  try {
    where = d.where;
  } catch (_) {}
  final tail = _detail(spec, code, args, where);
  try {
    lookTail[e] = tail;
  } catch (_) {}
}
