// tree モジュールの関数の表（日付は 'YYYY-MM-DD' の文字列。int・enum は number、long は bigint）
export default function tree({ Tree }) {
  return {
    'tree.tree.check': ['table', 'table', (a) => Tree.check(a)],
    'tree.tree.has_cycle': ['table', 'bool', (a) => Tree.hasCycle(a)],
    'tree.tree.cycle_members': ['table', 'list:string', (a) => Tree.cycleMembers(a)],
    'tree.tree.roots': ['table', 'list:string', (a) => Tree.roots(a)],
    'tree.tree.orphans': ['table', 'list:string', (a) => Tree.orphans(a)],
    'tree.tree.children': ['table string', 'list:string', (a, b) => Tree.children(a, b)],
    'tree.tree.descendants': ['table string bool', 'list:string', (a, b, c) => Tree.descendants(a, b, c)],
    'tree.tree.ancestors': ['table string', 'list:string', (a, b) => Tree.ancestors(a, b)],
    'tree.tree.path': ['table string string', 'string', (a, b, c) => Tree.path(a, b, c)],
    'tree.tree.depth': ['table string enum', 'int', (a, b, c) => Tree.depth(a, b, c)],
    'tree.tree.is_leaf': ['table string', 'bool', (a, b) => Tree.isLeaf(a, b)],
    'tree.tree.leaves': ['table', 'list:string', (a) => Tree.leaves(a)],
    'tree.tree.subtree_size': ['table string', 'int', (a, b) => Tree.subtreeSize(a, b)],
    'tree.tree.is_descendant': ['table string string', 'bool', (a, b, c) => Tree.isDescendant(a, b, c)],
    'tree.tree.lowest_common_ancestor': ['table string string', 'string', (a, b, c) => Tree.lowestCommonAncestor(a, b, c)],
    'tree.tree.would_cycle': ['table string string', 'bool', (a, b, c) => Tree.wouldCycle(a, b, c)],
    'tree.tree.dfs_order': ['table enum', 'table', (a, b) => Tree.dfsOrder(a, b)],
    'tree.tree.rollup': ['table enum', 'table', (a, b) => Tree.rollup(a, b)],
  };
}
