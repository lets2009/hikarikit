// 実行役（runner/runner.dart）が呼ぶ「突合」モジュールの関数の表。公開 API の一部ではない。
import 'combination.dart';
import 'match.dart';
import 'match_row.dart';
import 'hikarikit_tsugo_exception.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitTsugoException catch (e) {
          throw ('!INVALID', e.message);
        }
      }
    );

List<List<String>> _t(Object? o) => (o as List).map((r) => (r as List).cast<String>()).toList();

/// 突合モジュールの関数の表（id → 型・戻り値・呼び出し）
Map<String, _F> tsugoFunctions() => {
      'tsugo.match.reconcile': _f('table table string', 'table', (a) {
        return <List<Object?>>[
          for (final r in Match.reconcile(_t(a[0]), _t(a[1]), a[2] as String)) r.toList()
        ];
      }),
      'tsugo.match.summary': _f('table', 'string', (a) {
        return Match.summary([for (final r in _t(a[0])) MatchRow(r.isEmpty ? '' : r[0], 0, 0, '')]);
      }),
      'tsugo.combination.find': _f('list:long long string', 'string', (a) {
        final amounts = (a[0] as List).cast<int>();
        return Combination.find(amounts, a[1] as int, a[2] as String).join('|');
      }),
    };
