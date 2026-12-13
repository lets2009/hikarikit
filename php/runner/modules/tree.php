<?php

declare(strict_types=1);

use MileageTechno\HikariKit\Tree\Tree;

/** 実行役の関数の表: id => [引数の型（空白区切り）, 戻り値の型, 関数]。手本は python/runner/runner.py の _tree() */
return [
    'tree.tree.check' => ['table', 'table', function ($a) {
        return Tree::check($a);
    }],
    'tree.tree.has_cycle' => ['table', 'bool', function ($a) {
        return Tree::hasCycle($a);
    }],
    'tree.tree.cycle_members' => ['table', 'list:string', function ($a) {
        return Tree::cycleMembers($a);
    }],
    'tree.tree.roots' => ['table', 'list:string', function ($a) {
        return Tree::roots($a);
    }],
    'tree.tree.orphans' => ['table', 'list:string', function ($a) {
        return Tree::orphans($a);
    }],
    'tree.tree.children' => ['table string', 'list:string', function ($a, $b) {
        return Tree::children($a, $b);
    }],
    'tree.tree.descendants' => ['table string bool', 'list:string', function ($a, $b, $c) {
        return Tree::descendants($a, $b, $c);
    }],
    'tree.tree.ancestors' => ['table string', 'list:string', function ($a, $b) {
        return Tree::ancestors($a, $b);
    }],
    'tree.tree.path' => ['table string string', 'string', function ($a, $b, $c) {
        return Tree::path($a, $b, $c);
    }],
    'tree.tree.depth' => ['table string enum', 'int', function ($a, $b, $c) {
        return Tree::depth($a, $b, $c);
    }],
    'tree.tree.is_leaf' => ['table string', 'bool', function ($a, $b) {
        return Tree::isLeaf($a, $b);
    }],
    'tree.tree.leaves' => ['table', 'list:string', function ($a) {
        return Tree::leaves($a);
    }],
    'tree.tree.subtree_size' => ['table string', 'int', function ($a, $b) {
        return Tree::subtreeSize($a, $b);
    }],
    'tree.tree.is_descendant' => ['table string string', 'bool', function ($a, $b, $c) {
        return Tree::isDescendant($a, $b, $c);
    }],
    'tree.tree.lowest_common_ancestor' => ['table string string', 'string', function ($a, $b, $c) {
        return Tree::lowestCommonAncestor($a, $b, $c);
    }],
    'tree.tree.would_cycle' => ['table string string', 'bool', function ($a, $b, $c) {
        return Tree::wouldCycle($a, $b, $c);
    }],
    'tree.tree.dfs_order' => ['table enum', 'table', function ($a, $b) {
        return Tree::dfsOrder($a, $b);
    }],
    'tree.tree.rollup' => ['table enum', 'table', function ($a, $b) {
        return Tree::rollup($a, $b);
    }],
];
