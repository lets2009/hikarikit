//! ratio モジュール（hikarikit::ratio）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::ratio;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("ratio.rate.percent", "string string enum int enum", |a| {
            Ok(os(ratio::rate::percent(a[0].str(), a[1].str(), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("ratio.rate.share", "list:string int enum", |a| {
            Ok(ols(ratio::rate::share(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("ratio.rate.share_fit", "list:string int", |a| Ok(ols(ratio::rate::share_fit(&strs(&a[0]), a[1].int())?))),
        e("ratio.rate.growth", "string string int enum", |a| {
            Ok(os(ratio::rate::growth(a[0].str(), a[1].str(), a[2].int(), a[3].int())?))
        }),
        e("ratio.rate.achievement", "string string string int enum", |a| {
            Ok(os(ratio::rate::achievement(a[0].str(), a[1].str(), a[2].str(), a[3].int(), a[4].int())?))
        }),
        e("ratio.rate.contribution", "list:string list:string enum int enum", |a| {
            Ok(ols(ratio::rate::contribution(&strs(&a[0]), &strs(&a[1]), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("ratio.rate.series_change", "table int int enum", |a| {
            Ok(t(ratio::rate::series_change(a[0].table(), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("ratio.series.moving_average", "list:string int int int enum", |a| {
            Ok(ls(ratio::series::moving_average(&strs(&a[0]), a[1].int(), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("ratio.series.cumulative", "list:string", |a| Ok(ls(ratio::series::cumulative(&strs(&a[0]))?))),
        e("ratio.series.cumulative_share", "list:string int enum", |a| {
            Ok(ols(ratio::series::cumulative_share(&strs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("ratio.series.index", "list:string int int enum", |a| {
            Ok(ols(ratio::series::index(&strs(&a[0]), a[1].int(), a[2].int(), a[3].int())?))
        }),
    ]
}
