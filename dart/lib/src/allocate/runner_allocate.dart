// 実行役（runner/runner.dart）が呼ぶ「按分・単価」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'average.dart';
import 'price.dart';
import 'split.dart';

Map<String, RunnerFn> allocateFunctions() => {
      'allocate.split.by_ratio':
          rf('long list:long enum', 'list:long', (a) => AllocateSplit.byRatio(ai(a[0]), al(a[1]), ai(a[2]))),
      'allocate.split.equal': rf('long int enum', 'list:long', (a) => AllocateSplit.equal(ai(a[0]), ai(a[1]), ai(a[2]))),
      'allocate.split.discount':
          rf('list:long long enum', 'list:long', (a) => AllocateSplit.discount(al(a[0]), ai(a[1]), ai(a[2]))),
      'allocate.split.tax_to_lines': rf('list:long int enum enum', 'table',
          (a) => AllocateSplit.taxToLines(al(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'allocate.price.line_total':
          rf('string string enum', 'long', (a) => AllocatePrice.lineTotal(as_(a[0]), as_(a[1]), ai(a[2]))),
      'allocate.price.apply_rate':
          rf('long string enum', 'long', (a) => AllocatePrice.applyRate(ai(a[0]), as_(a[1]), ai(a[2]))),
      'allocate.price.discount': rf('long enum string enum', 'long',
          (a) => AllocatePrice.discount(ai(a[0]), ai(a[1]), as_(a[2]), ai(a[3]))),
      'allocate.price.margin_to_markup':
          rf('string int enum', 'string', (a) => AllocatePrice.marginToMarkup(as_(a[0]), ai(a[1]), ai(a[2]))),
      'allocate.price.markup_to_margin':
          rf('string int enum', 'string', (a) => AllocatePrice.markupToMargin(as_(a[0]), ai(a[1]), ai(a[2]))),
      'allocate.price.price_from_cost': rf('long enum string enum', 'long',
          (a) => AllocatePrice.priceFromCost(ai(a[0]), ai(a[1]), as_(a[2]), ai(a[3]))),
      'allocate.average.weighted': rf('list:string list:string int enum', 'string',
          (a) => AllocateAverage.weighted(aS(a[0]), aS(a[1]), ai(a[2]), ai(a[3]))),
      'allocate.average.moving':
          rf('table int enum', 'table', (a) => AllocateAverage.moving(at(a[0]), ai(a[1]), ai(a[2]))),
      'allocate.average.total': rf('table string int enum', 'list:string',
          (a) => AllocateAverage.total(at(a[0]), as_(a[1]), ai(a[2]), ai(a[3]))),
    };
