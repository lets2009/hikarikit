// 実行役（runner/runner.dart）が呼ぶ「tree」モジュールの関数の表。公開 API の一部ではない。
import 'tree.dart';
import '../bizcore/runner_support.dart';

Map<String, RunnerFn> treeFunctions() => {
      'tree.tree.check': rf('table', 'table', (a) => Tree.check(at(a[0]))),
      'tree.tree.has_cycle': rf('table', 'bool', (a) => Tree.hasCycle(at(a[0]))),
      'tree.tree.cycle_members': rf('table', 'list:string', (a) => Tree.cycleMembers(at(a[0]))),
      'tree.tree.roots': rf('table', 'list:string', (a) => Tree.roots(at(a[0]))),
      'tree.tree.orphans': rf('table', 'list:string', (a) => Tree.orphans(at(a[0]))),
      'tree.tree.children': rf('table string', 'list:string', (a) => Tree.children(at(a[0]), as_(a[1]))),
      'tree.tree.descendants': rf('table string bool', 'list:string', (a) => Tree.descendants(at(a[0]), as_(a[1]), ab(a[2]))),
      'tree.tree.ancestors': rf('table string', 'list:string', (a) => Tree.ancestors(at(a[0]), as_(a[1]))),
      'tree.tree.path': rf('table string string', 'string', (a) => Tree.path(at(a[0]), as_(a[1]), as_(a[2]))),
      'tree.tree.depth': rf('table string enum', 'int', (a) => Tree.depth(at(a[0]), as_(a[1]), ai(a[2]))),
      'tree.tree.is_leaf': rf('table string', 'bool', (a) => Tree.isLeaf(at(a[0]), as_(a[1]))),
      'tree.tree.leaves': rf('table', 'list:string', (a) => Tree.leaves(at(a[0]))),
      'tree.tree.subtree_size': rf('table string', 'int', (a) => Tree.subtreeSize(at(a[0]), as_(a[1]))),
      'tree.tree.is_descendant': rf('table string string', 'bool', (a) => Tree.isDescendant(at(a[0]), as_(a[1]), as_(a[2]))),
      'tree.tree.lowest_common_ancestor': rf('table string string', 'string', (a) => Tree.lowestCommonAncestor(at(a[0]), as_(a[1]), as_(a[2]))),
      'tree.tree.would_cycle': rf('table string string', 'bool', (a) => Tree.wouldCycle(at(a[0]), as_(a[1]), as_(a[2]))),
      'tree.tree.dfs_order': rf('table enum', 'table', (a) => Tree.dfsOrder(at(a[0]), ai(a[1]))),
      'tree.tree.rollup': rf('table enum', 'table', (a) => Tree.rollup(at(a[0]), ai(a[1]))),
    };
