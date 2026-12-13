// 実行役（runner/runner.dart）が呼ぶ「ranking」モジュールの関数の表。公開 API の一部ではない。
import 'ranking.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> rankingFunctions() => {
      'ranking.rank.rank': rf('list:string enum enum', 'list:string', (a) => Rank.rank(aS(a[0]), ai(a[1]), ai(a[2]))),
      'ranking.rank.rank_table': rf('table enum enum', 'table', (a) => Rank.rankTable(at(a[0]), ai(a[1]), ai(a[2]))),
      'ranking.rank.top_n': rf('table int enum bool', 'table', (a) => Rank.topN(at(a[0]), ai(a[1]), ai(a[2]), ab(a[3]))),
      'ranking.rank.percent_rank': rf('list:string string int enum', 'string', (a) => Rank.percentRank(aS(a[0]), as_(a[1]), ai(a[2]), ai(a[3]))),
      'ranking.rank.deviation_score': rf('list:string int enum', 'list:string', (a) => Rank.deviationScore(aS(a[0]), ai(a[1]), ai(a[2]))),
      'ranking.abc.classify': rf('table string', 'table', (a) => Abc.classify(at(a[0]), as_(a[1]))),
      'ranking.abc.summary': rf('table int enum', 'table', (a) => Abc.summary(at(a[0]), ai(a[1]), ai(a[2]))),
      'ranking.abc.pareto_count': rf('list:string string', 'int', (a) => Abc.paretoCount(aS(a[0]), as_(a[1]))),
    };
