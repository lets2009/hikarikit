//! ranking モジュール（hikarikit::ranking）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::ranking;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("ranking.rank.rank", "list:string enum enum", |a| {
            Ok(ls(ranking::rank::rank(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("ranking.rank.rank_table", "table enum enum", |a| {
            Ok(t(ranking::rank::rank_table(a[0].table(), a[1].int(), a[2].int())?))
        }),
        e("ranking.rank.top_n", "table int enum bool", |a| {
            Ok(t(ranking::rank::top_n(a[0].table(), a[1].int(), a[2].int(), a[3].bool())?))
        }),
        e("ranking.rank.percent_rank", "list:string string int enum", |a| {
            Ok(os(ranking::rank::percent_rank(&strs(&a[0]), a[1].str(), a[2].int(), a[3].int())?))
        }),
        e("ranking.rank.deviation_score", "list:string int enum", |a| {
            Ok(ls(ranking::rank::deviation_score(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("ranking.abc.classify", "table string", |a| Ok(t(ranking::abc::classify(a[0].table(), a[1].str())?))),
        e("ranking.abc.summary", "table int enum", |a| {
            Ok(ot(ranking::abc::summary(a[0].table(), a[1].int(), a[2].int())?))
        }),
        e("ranking.abc.pareto_count", "list:string string", |a| Ok(on(ranking::abc::pareto_count(&strs(&a[0]), a[1].str())?))),
    ]
}
