// 実行役（runner/runner.dart）が呼ぶ「ratio」モジュールの関数の表。公開 API の一部ではない。
import 'ratio.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> ratioFunctions() => {
      'ratio.rate.percent': rf('string string enum int enum', 'string', (a) => RatioRate.percent(as_(a[0]), as_(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'ratio.rate.share': rf('list:string int enum', 'list:string', (a) => RatioRate.share(aS(a[0]), ai(a[1]), ai(a[2]))),
      'ratio.rate.share_fit': rf('list:string int', 'list:string', (a) => RatioRate.shareFit(aS(a[0]), ai(a[1]))),
      'ratio.rate.growth': rf('string string int enum', 'string', (a) => RatioRate.growth(as_(a[0]), as_(a[1]), ai(a[2]), ai(a[3]))),
      'ratio.rate.achievement': rf('string string string int enum', 'string', (a) => RatioRate.achievement(as_(a[0]), as_(a[1]), as_(a[2]), ai(a[3]), ai(a[4]))),
      'ratio.rate.contribution': rf('list:string list:string enum int enum', 'list:string', (a) => RatioRate.contribution(aS(a[0]), aS(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'ratio.rate.series_change': rf('table int int enum', 'table', (a) => RatioRate.seriesChange(at(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'ratio.series.moving_average': rf('list:string int int int enum', 'list:string', (a) => Series.movingAverage(aS(a[0]), ai(a[1]), ai(a[2]), ai(a[3]), ai(a[4]))),
      'ratio.series.cumulative': rf('list:string', 'list:string', (a) => Series.cumulative(aS(a[0]))),
      'ratio.series.cumulative_share': rf('list:string int enum', 'list:string', (a) => Series.cumulativeShare(aS(a[0]), ai(a[1]), ai(a[2]))),
      'ratio.series.index': rf('list:string int int enum', 'list:string', (a) => Series.index(aS(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
    };
