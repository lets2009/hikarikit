# tree の関数の表。runner.pl が読み込む（docs/porting-guide-4.md）。
use strict;
use warnings;
return {
    name     => 'tree',
    requires => ['HikariKit::Tree'],
    funcs    => [
        ['tree.tree.check', 'table', 'table', 'HikariKit::Tree::check'],
        ['tree.tree.has_cycle', 'table', 'bool', 'HikariKit::Tree::has_cycle'],
        ['tree.tree.cycle_members', 'table', 'list:string', 'HikariKit::Tree::cycle_members'],
        ['tree.tree.roots', 'table', 'list:string', 'HikariKit::Tree::roots'],
        ['tree.tree.orphans', 'table', 'list:string', 'HikariKit::Tree::orphans'],
        ['tree.tree.children', 'table string', 'list:string', 'HikariKit::Tree::children'],
        ['tree.tree.descendants', 'table string bool', 'list:string', 'HikariKit::Tree::descendants'],
        ['tree.tree.ancestors', 'table string', 'list:string', 'HikariKit::Tree::ancestors'],
        ['tree.tree.path', 'table string string', 'string', 'HikariKit::Tree::path'],
        ['tree.tree.depth', 'table string enum', 'int', 'HikariKit::Tree::depth'],
        ['tree.tree.is_leaf', 'table string', 'bool', 'HikariKit::Tree::is_leaf'],
        ['tree.tree.leaves', 'table', 'list:string', 'HikariKit::Tree::leaves'],
        ['tree.tree.subtree_size', 'table string', 'int', 'HikariKit::Tree::subtree_size'],
        ['tree.tree.is_descendant', 'table string string', 'bool', 'HikariKit::Tree::is_descendant'],
        ['tree.tree.lowest_common_ancestor', 'table string string', 'string', 'HikariKit::Tree::lowest_common_ancestor'],
        ['tree.tree.would_cycle', 'table string string', 'bool', 'HikariKit::Tree::would_cycle'],
        ['tree.tree.dfs_order', 'table enum', 'table', 'HikariKit::Tree::dfs_order'],
        ['tree.tree.rollup', 'table enum', 'table', 'HikariKit::Tree::rollup'],
    ],
};
