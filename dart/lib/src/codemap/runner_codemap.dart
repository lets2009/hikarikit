// 実行役（runner/runner.dart）が呼ぶ「コード変換表」モジュールの関数の表。公開 API の一部ではない。
import '../bizcore/runner_support.dart';
import 'codemap.dart';

Map<String, RunnerFn> codemapFunctions() => {
      'codemap.map.apply':
          rf('string table string', 'string', (a) => CodemapMap.apply(as_(a[0]), at(a[1]), as_(a[2]))),
      'codemap.map.apply_all':
          rf('list:string table string', 'list:string', (a) => CodemapMap.applyAll(aS(a[0]), at(a[1]), as_(a[2]))),
      'codemap.map.apply_column': rf('table int table string', 'table',
          (a) => CodemapMap.applyColumn(at(a[0]), ai(a[1]), at(a[2]), as_(a[3]))),
      'codemap.map.check': rf('table string', 'table', (a) => CodemapMap.check(at(a[0]), as_(a[1]))),
      'codemap.map.compose': rf('table table string', 'table', (a) => CodemapMap.compose(at(a[0]), at(a[1]), as_(a[2]))),
      'codemap.map.find_cycles': rf('table string', 'table', (a) => CodemapMap.findCycles(at(a[0]), as_(a[1]))),
      'codemap.map.invert': rf('table string', 'table', (a) => CodemapMap.invert(at(a[0]), as_(a[1]))),
      'codemap.map.many_to_one': rf('table string', 'table', (a) => CodemapMap.manyToOne(at(a[0]), as_(a[1]))),
      'codemap.map.normalize_key': rf('string int', 'string', (a) => CodemapMap.normalizeKey(as_(a[0]), ai(a[1]))),
      'codemap.map.one_to_many': rf('table string', 'table', (a) => CodemapMap.oneToMany(at(a[0]), as_(a[1]))),
      'codemap.map.unmapped':
          rf('list:string table string', 'list:string', (a) => CodemapMap.unmapped(aS(a[0]), at(a[1]), as_(a[2]))),
      'codemap.map.unused':
          rf('list:string table string', 'list:string', (a) => CodemapMap.unused(aS(a[0]), at(a[1]), as_(a[2]))),
    };
