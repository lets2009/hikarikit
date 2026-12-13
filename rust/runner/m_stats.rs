//! stats モジュール（hikarikit::stats）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::stats;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("stats.basic.count", "list:string", |a| Ok(n(stats::basic::count(&strs(&a[0]))?))),
        e("stats.basic.sum", "list:string", |a| Ok(s(stats::basic::sum(&strs(&a[0]))?))),
        e("stats.basic.min", "list:string", |a| Ok(os(stats::basic::min(&strs(&a[0]))?))),
        e("stats.basic.max", "list:string", |a| Ok(os(stats::basic::max(&strs(&a[0]))?))),
        e("stats.basic.range", "list:string", |a| Ok(os(stats::basic::range(&strs(&a[0]))?))),
        e("stats.basic.mean", "list:string int enum", |a| {
            Ok(os(stats::basic::mean(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("stats.basic.median", "list:string int enum", |a| {
            Ok(os(stats::basic::median(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("stats.basic.mode", "list:string enum", |a| Ok(os(stats::basic::mode(&strs(&a[0]), a[1].int())?))),
        e("stats.basic.modes", "list:string", |a| Ok(ols(stats::basic::modes(&strs(&a[0]))?))),
        e("stats.basic.quantile", "list:string string enum int enum", |a| {
            Ok(os(stats::basic::quantile(&strs(&a[0]), a[1].str(), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("stats.basic.iqr", "list:string enum int enum", |a| {
            Ok(os(stats::basic::iqr(&strs(&a[0]), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("stats.basic.variance", "list:string enum int enum", |a| {
            Ok(os(stats::basic::variance(&strs(&a[0]), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("stats.basic.stddev", "list:string enum int enum", |a| {
            Ok(os(stats::basic::stddev(&strs(&a[0]), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("stats.basic.covariance", "list:string list:string enum int enum", |a| {
            Ok(os(stats::basic::covariance(&strs(&a[0]), &strs(&a[1]), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("stats.basic.weighted_mean", "list:string list:string int enum", |a| {
            Ok(os(stats::basic::weighted_mean(&strs(&a[0]), &strs(&a[1]), a[2].int(), a[3].int())?))
        }),
        e("stats.basic.sqrt", "string int enum", |a| Ok(s(stats::basic::sqrt(a[0].str(), a[1].int(), a[2].int())?))),
        e("stats.basic.round", "string int enum", |a| Ok(s(stats::basic::round(a[0].str(), a[1].int(), a[2].int())?))),
    ]
}
