// 実行役（runner/runner.dart）が呼ぶ「report」モジュールの関数の表。公開 API の一部ではない。
import 'report.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> reportFunctions() => {
      'report.break.insert_totals': rf('table string', 'table', (a) => Break.insertTotals(at(a[0]), as_(a[1]))),
      'report.break.break_levels': rf('table string', 'list:int', (a) => Break.breakLevels(at(a[0]), as_(a[1]))),
      'report.break.running_total': rf('table string', 'list:string', (a) => Break.runningTotal(at(a[0]), as_(a[1]))),
      'report.page.breaks': rf('list:string int string', 'list:int', (a) => Page.breaks(aS(a[0]), ai(a[1]), as_(a[2]))),
      'report.page.numbers': rf('list:string int string', 'list:int', (a) => Page.numbers(aS(a[0]), ai(a[1]), as_(a[2]))),
      'report.page.carry': rf('list:string list:int', 'table', (a) => Page.carry(aS(a[0]), al(a[1]))),
      'report.format.blank_repeats': rf('table string', 'table', (a) => Format.blankRepeats(at(a[0]), as_(a[1]))),
      'report.format.display_width': rf('string', 'int', (a) => Format.displayWidth(as_(a[0]))),
      'report.format.fit': rf('string int enum enum', 'string', (a) => Format.fit(as_(a[0]), ai(a[1]), ai(a[2]), ai(a[3]))),
      'report.format.amount': rf('string int enum bool bool', 'string', (a) => Format.amount(as_(a[0]), ai(a[1]), ai(a[2]), ab(a[3]), ab(a[4]))),
    };
