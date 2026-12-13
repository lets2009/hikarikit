//! aggregate モジュール（hikarikit::aggregate）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::aggregate;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("aggregate.period.period_of", "string enum string", |a| {
            Ok(s(aggregate::period::period_of(a[0].str(), a[1].int(), a[2].str())?))
        }),
        e("aggregate.period.list_periods", "string string enum string", |a| {
            Ok(ls(aggregate::period::list_periods(a[0].str(), a[1].str(), a[2].int(), a[3].str())?))
        }),
        e("aggregate.period.by_period", "table enum string", |a| {
            Ok(t(aggregate::period::by_period(a[0].table(), a[1].int(), a[2].str())?))
        }),
        e("aggregate.age.age_band", "int int int", |a| {
            Ok(s(aggregate::age::age_band(a[0].int(), a[1].int(), a[2].int())?))
        }),
        e("aggregate.age.by_age_band", "list:string string int int", |a| {
            Ok(t(aggregate::age::by_age_band(&strs(&a[0]), a[1].str(), a[2].int(), a[3].int())?))
        }),
        e("aggregate.histogram.bins", "list:string string", |a| Ok(t(aggregate::histogram::bins(&strs(&a[0]), a[1].str())?))),
        e("aggregate.histogram.class_of", "string string string int", |a| {
            Ok(ls(aggregate::histogram::class_of(a[0].str(), a[1].str(), a[2].str(), a[3].int())?))
        }),
        e("aggregate.cross.crosstab", "table string", |a| Ok(t(aggregate::cross::crosstab(a[0].table(), a[1].str())?))),
        e("aggregate.group.group_by", "table string", |a| Ok(t(aggregate::group::group_by(a[0].table(), a[1].str())?))),
    ]
}
