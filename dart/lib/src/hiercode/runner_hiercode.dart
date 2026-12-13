// 実行役（runner/runner.dart）が呼ぶ「hiercode」モジュールの関数の表。公開 API の一部ではない。
import 'hiercode.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> hiercodeFunctions() => {
      'hiercode.code.validate': rf('string string', 'bool', (a) => HierCode.validate(as_(a[0]), as_(a[1]))),
      'hiercode.code.level': rf('string string', 'int', (a) => HierCode.level(as_(a[0]), as_(a[1]))),
      'hiercode.code.segments': rf('string string', 'list:string', (a) => HierCode.segments(as_(a[0]), as_(a[1]))),
      'hiercode.code.join': rf('list:string string', 'string', (a) => HierCode.join(aS(a[0]), as_(a[1]))),
      'hiercode.code.parent': rf('string string', 'string', (a) => HierCode.parent(as_(a[0]), as_(a[1]))),
      'hiercode.code.ancestors': rf('string string', 'list:string', (a) => HierCode.ancestors(as_(a[0]), as_(a[1]))),
      'hiercode.code.is_ancestor': rf('string string string', 'bool', (a) => HierCode.isAncestor(as_(a[0]), as_(a[1]), as_(a[2]))),
      'hiercode.code.sort': rf('list:string string', 'list:string', (a) => HierCode.sort(aS(a[0]), as_(a[1]))),
      'hiercode.code.to_table': rf('list:string string', 'table', (a) => HierCode.toTable(aS(a[0]), as_(a[1]))),
      'hiercode.code.from_table': rf('table string', 'table', (a) => HierCode.fromTable(at(a[0]), as_(a[1]))),
      'hiercode.code.next_sibling': rf('list:string string string enum', 'string', (a) => HierCode.nextSibling(aS(a[0]), as_(a[1]), as_(a[2]), ai(a[3]))),
    };
