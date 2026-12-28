// 実行役（runner/runner.dart）が呼ぶ、拡充の新しいモジュールの関数の表の共通の部品。公開 API の一部ではない。
//
// 関数の表の 1 件: (引数の型の並び（空白区切り・末尾 ? は省略可）, 戻り値の型, 呼び出し)。
// 呼び出しの中で投げられたこのライブラリの例外（[HikariKitError]・日付の例外・法律の例外など）は、
// 実行役の書き方 `(!種類@場所, メッセージ)` の組にして投げ直す。拡充のモジュールは long の引数の −2^63 を !INVALID にする。
import 'errors.dart';
import 'num.dart';
import '../com_error_codes.dart';

typedef RunnerFn = (String, String, Object? Function(List<Object?>));

/// 例外 [e] を実行役の書き方 (`!INVALID@場所`, メッセージ) にする。このライブラリの例外でなければ null。
(String, String)? wireError(Object e) {
  if (e is HikariKitError) return (e.code, e.message);
  final name = e.runtimeType.toString();
  if (name.startsWith('HikariKit')) {
    final d = e as dynamic;
    String? kind;
    String? where;
    String message = '$e';
    try {
      kind = d.kindName as String;
    } catch (_) {}
    try {
      where = d.where as String?;
    } catch (_) {}
    try {
      message = d.message as String;
    } catch (_) {}
    // 種類を持たない例外（法律の例外など）は !INVALID
    return ('!${kind ?? 'INVALID'}${where != null ? '@$where' : ''}', message);
  }
  return null;
}

/// 関数の表の 1 件を作る。拡充の新しいモジュールの関数として、long の引数の −2^63 を !INVALID にし、例外を書き換える。
RunnerFn rf(String types, String ret, Object? Function(List<Object?> a) fn) {
  final tl = types.isEmpty ? <String>[] : types.split(' ');
  final longs = <int>[for (var i = 0; i < tl.length; i++) if (tl[i] == 'long' || tl[i] == 'long?') i];
  return (
    types,
    ret,
    (a) {
      if (!isWeb) {
        for (final i in longs) {
          if (i < a.length && a[i] != null && a[i] == int64Min) {
            throw ('!INVALID', '[${ComErrorCodes.int64Min}] 64 ビットの最小値は受けません');
          }
        }
      }
      try {
        return fn(a);
      } catch (e) {
        final w = wireError(e);
        if (w != null) throw w;
        rethrow;
      }
    }
  );
}

int ai(Object? o) => o as int;
String as_(Object? o) => o as String;
bool ab(Object? o) => o as bool;
List<List<String>> at(Object? o) => o as List<List<String>>;
List<int> al(Object? o) => (o as List).cast<int>();
List<String> aS(Object? o) => (o as List).cast<String>();
