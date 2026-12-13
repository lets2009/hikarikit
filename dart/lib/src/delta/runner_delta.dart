// 実行役（runner/runner.dart）が呼ぶ「差分の抽出」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'delta.dart';

Map<String, RunnerFn> deltaFunctions() => {
      'delta.diff.added': rf('table table string', 'table', (a) => DeltaDiff.added(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.changed_columns':
          rf('table table string', 'table', (a) => DeltaDiff.changedColumns(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.changed_rows':
          rf('table table string', 'table', (a) => DeltaDiff.changedRows(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.deleted': rf('table table string', 'table', (a) => DeltaDiff.deleted(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.diff': rf('table table string', 'table', (a) => DeltaDiff.diff(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.is_same': rf('table table string', 'bool', (a) => DeltaDiff.isSame(at(a[0]), at(a[1]), as_(a[2]))),
      'delta.diff.summary': rf('table table string', 'list:int', (a) => DeltaDiff.summary(at(a[0]), at(a[1]), as_(a[2]))),
    };
