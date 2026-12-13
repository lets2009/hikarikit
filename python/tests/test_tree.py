import unittest

from hikarikit.tree import Tree

from hikarikit.bizcore import HikariKitError

from .vectors import check_wire

TABLES = ["tree_diag.tsv", "tree_order.tsv", "tree_query.tsv"]
FNS = {  # python/runner/runner.py の表と同じ形: id -> (引数の型, 戻り値の型, 関数)
    "tree.tree.check": ("table", "table", lambda a: Tree.check(a)),
    "tree.tree.has_cycle": ("table", "bool", lambda a: Tree.has_cycle(a)),
    "tree.tree.cycle_members": ("table", "list:string", lambda a: Tree.cycle_members(a)),
    "tree.tree.roots": ("table", "list:string", lambda a: Tree.roots(a)),
    "tree.tree.orphans": ("table", "list:string", lambda a: Tree.orphans(a)),
    "tree.tree.children": ("table string", "list:string", lambda a, b: Tree.children(a, b)),
    "tree.tree.descendants": ("table string bool", "list:string", lambda a, b, c: Tree.descendants(a, b, c)),
    "tree.tree.ancestors": ("table string", "list:string", lambda a, b: Tree.ancestors(a, b)),
    "tree.tree.path": ("table string string", "string", lambda a, b, c: Tree.path(a, b, c)),
    "tree.tree.depth": ("table string enum", "int", lambda a, b, c: Tree.depth(a, b, c)),
    "tree.tree.is_leaf": ("table string", "bool", lambda a, b: Tree.is_leaf(a, b)),
    "tree.tree.leaves": ("table", "list:string", lambda a: Tree.leaves(a)),
    "tree.tree.subtree_size": ("table string", "int", lambda a, b: Tree.subtree_size(a, b)),
    "tree.tree.is_descendant": ("table string string", "bool", lambda a, b, c: Tree.is_descendant(a, b, c)),
    "tree.tree.lowest_common_ancestor": ("table string string", "string", lambda a, b, c: Tree.lowest_common_ancestor(a, b, c)),
    "tree.tree.would_cycle": ("table string string", "bool", lambda a, b, c: Tree.would_cycle(a, b, c)),
    "tree.tree.dfs_order": ("table enum", "table", lambda a, b: Tree.dfs_order(a, b)),
    "tree.tree.rollup": ("table enum", "table", lambda a, b: Tree.rollup(a, b)),
}


class TreeVectorsTest(unittest.TestCase):
    def test_全関数の正解表(self):
        self.assertEqual(18, len(FNS))
        self.assertTrue(check_wire(self, TABLES, FNS) > 100)

class TreeApiTest(unittest.TestCase):
    T = [["a", ""], ["b", "a"], ["c", "a"], ["d", "b"]]

    def test_子孫と深さ(self):
        self.assertEqual(["b", "d", "c"], Tree.descendants(self.T, "a", False))
        self.assertEqual(3, Tree.depth(self.T, "d", 1))
        self.assertEqual("a", Tree.lowest_common_ancestor(self.T, "d", "c"))

    def test_循環と診断(self):
        self.assertTrue(Tree.has_cycle([["a", "b"], ["b", "a"]]))
        self.assertEqual([["ORPHAN", "c", "zzz"]], Tree.check([["a", ""], ["c", "zzz"]]))
        with self.assertRaises(HikariKitError):
            Tree.roots([["a", "b"], ["b", "a"]])
