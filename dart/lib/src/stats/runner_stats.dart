// 実行役（runner/runner.dart）が呼ぶ「stats」モジュールの関数の表。公開 API の一部ではない。
import 'stats.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> statsFunctions() => {
      'stats.basic.count': rf('list:string', 'int', (a) => Stats.count(aS(a[0]))),
      'stats.basic.sum': rf('list:string', 'string', (a) => Stats.sum(aS(a[0]))),
      'stats.basic.min': rf('list:string', 'string', (a) => Stats.min(aS(a[0]))),
      'stats.basic.max': rf('list:string', 'string', (a) => Stats.max(aS(a[0]))),
      'stats.basic.range': rf('list:string', 'string', (a) => Stats.range(aS(a[0]))),
      'stats.basic.mean': rf('list:string int enum', 'string', (a) => Stats.mean(aS(a[0]), ai(a[1]), ai(a[2]))),
      'stats.basic.median': rf('list:string int enum', 'string', (a) => Stats.median(aS(a[0]), ai(a[1]), ai(a[2]))),
      'stats.basic.mode': rf('list:string enum', 'string', (a) => Stats.mode(aS(a[0]), ai(a[1]))),
      'stats.basic.modes': rf('list:string', 'list:string', (a) => Stats.modes(aS(a[0]))),
      'stats.basic.quantile': rf('list:string string enum int enum', 'string', (a) => Stats.quantile(aS(a[0]), as_(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'stats.basic.iqr': rf('list:string enum int enum', 'string', (a) => Stats.iqr(aS(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'stats.basic.variance': rf('list:string enum int enum', 'string', (a) => Stats.variance(aS(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'stats.basic.stddev': rf('list:string enum int enum', 'string', (a) => Stats.stddev(aS(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'stats.basic.covariance': rf('list:string list:string enum int enum', 'string', (a) => Stats.covariance(aS(a[0]), aS(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'stats.basic.weighted_mean': rf('list:string list:string int enum', 'string', (a) => Stats.weightedMean(aS(a[0]), aS(a[1]), ai(a[2]), ai(a[3]))),
      'stats.basic.sqrt': rf('string int enum', 'string', (a) => Stats.sqrt(as_(a[0]), ai(a[1]), ai(a[2]))),
      'stats.basic.round': rf('string int enum', 'string', (a) => Stats.round(as_(a[0]), ai(a[1]), ai(a[2]))),
    };
