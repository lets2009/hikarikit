// 実行役（runner/runner.dart）が呼ぶ「aggregate」モジュールの関数の表。公開 API の一部ではない。
import 'aggregate.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> aggregateFunctions() => {
      'aggregate.period.period_of': rf('string enum string', 'string', (a) => AggregatePeriod.periodOf(as_(a[0]), ai(a[1]), as_(a[2]))),
      'aggregate.period.list_periods': rf('string string enum string', 'list:string', (a) => AggregatePeriod.listPeriods(as_(a[0]), as_(a[1]), ai(a[2]), as_(a[3]))),
      'aggregate.period.by_period': rf('table enum string', 'table', (a) => AggregatePeriod.byPeriod(at(a[0]), ai(a[1]), as_(a[2]))),
      'aggregate.age.age_band': rf('int int int', 'string', (a) => Age.ageBand(ai(a[0]), ai(a[1]), ai(a[2]))),
      'aggregate.age.by_age_band': rf('list:string string int int', 'table', (a) => Age.byAgeBand(aS(a[0]), as_(a[1]), ai(a[2]), ai(a[3]))),
      'aggregate.histogram.bins': rf('list:string string', 'table', (a) => Histogram.bins(aS(a[0]), as_(a[1]))),
      'aggregate.histogram.class_of': rf('string string string int', 'list:string', (a) => Histogram.classOf(as_(a[0]), as_(a[1]), as_(a[2]), ai(a[3]))),
      'aggregate.cross.crosstab': rf('table string', 'table', (a) => Cross.crosstab(at(a[0]), as_(a[1]))),
      'aggregate.group.group_by': rf('table string', 'table', (a) => Group.groupBy(at(a[0]), as_(a[1]))),
    };
