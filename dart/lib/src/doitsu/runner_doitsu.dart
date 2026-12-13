// 実行役（runner/runner.dart）が呼ぶ「同一判定」モジュールの関数の表。公開 API の一部ではない。
import 'cluster.dart';
import 'score.dart';
import 'hikarikit_doitsu_exception.dart';

typedef _F = (String, String, Object? Function(List<Object?>));

_F _f(String types, String ret, Object? Function(List<Object?> a) fn) => (
      types,
      ret,
      (a) {
        try {
          return fn(a);
        } on HikariKitDoitsuException catch (e) {
          throw ('!INVALID', e.message);
        }
      }
    );

List<List<String>> _t(Object? o) => (o as List).map((r) => (r as List).cast<String>()).toList();

/// 同一判定モジュールの関数の表（id → 型・戻り値・呼び出し）
Map<String, _F> doitsuFunctions() => {
      'doitsu.score.pair': _f('list:string list:string string', 'string', (a) {
        return Score.pair((a[0] as List).cast<String>(), (a[1] as List).cast<String>(), a[2] as String).toString();
      }),
      'doitsu.cluster.group': _f('table string', 'table', (a) {
        return <List<Object?>>[for (final r in Cluster.group(_t(a[0]), a[1] as String)) r.toList()];
      }),
      'doitsu.cluster.pairs': _f('table string', 'table', (a) {
        return <List<Object?>>[for (final r in Cluster.pairs(_t(a[0]), a[1] as String)) r.toList()];
      }),
    };
