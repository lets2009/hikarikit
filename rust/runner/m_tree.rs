//! tree モジュール（hikarikit::tree）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::tree;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("tree.tree.check", "table", |a| Ok(t(tree::tree::check(a[0].table())?))),
        e("tree.tree.has_cycle", "table", |a| Ok(b(tree::tree::has_cycle(a[0].table())?))),
        e("tree.tree.cycle_members", "table", |a| Ok(ls(tree::tree::cycle_members(a[0].table())?))),
        e("tree.tree.roots", "table", |a| Ok(ls(tree::tree::roots(a[0].table())?))),
        e("tree.tree.orphans", "table", |a| Ok(ls(tree::tree::orphans(a[0].table())?))),
        e("tree.tree.children", "table string", |a| Ok(ls(tree::tree::children(a[0].table(), a[1].str())?))),
        e("tree.tree.descendants", "table string bool", |a| {
            Ok(ls(tree::tree::descendants(a[0].table(), a[1].str(), a[2].bool())?))
        }),
        e("tree.tree.ancestors", "table string", |a| Ok(ls(tree::tree::ancestors(a[0].table(), a[1].str())?))),
        e("tree.tree.path", "table string string", |a| Ok(s(tree::tree::path(a[0].table(), a[1].str(), a[2].str())?))),
        e("tree.tree.depth", "table string enum", |a| Ok(n(tree::tree::depth(a[0].table(), a[1].str(), a[2].int())?))),
        e("tree.tree.is_leaf", "table string", |a| Ok(b(tree::tree::is_leaf(a[0].table(), a[1].str())?))),
        e("tree.tree.leaves", "table", |a| Ok(ls(tree::tree::leaves(a[0].table())?))),
        e("tree.tree.subtree_size", "table string", |a| Ok(n(tree::tree::subtree_size(a[0].table(), a[1].str())?))),
        e("tree.tree.is_descendant", "table string string", |a| {
            Ok(b(tree::tree::is_descendant(a[0].table(), a[1].str(), a[2].str())?))
        }),
        e("tree.tree.lowest_common_ancestor", "table string string", |a| {
            Ok(os(tree::tree::lowest_common_ancestor(a[0].table(), a[1].str(), a[2].str())?))
        }),
        e("tree.tree.would_cycle", "table string string", |a| {
            Ok(b(tree::tree::would_cycle(a[0].table(), a[1].str(), a[2].str())?))
        }),
        e("tree.tree.dfs_order", "table enum", |a| Ok(t(tree::tree::dfs_order(a[0].table(), a[1].int())?))),
        e("tree.tree.rollup", "table enum", |a| Ok(t(tree::tree::rollup(a[0].table(), a[1].int())?))),
    ]
}
