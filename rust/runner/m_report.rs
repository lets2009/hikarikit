//! report モジュール（hikarikit::report）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{longs, strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::report;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("report.break.insert_totals", "table string", |a| Ok(t(report::break_::insert_totals(a[0].table(), a[1].str())?))),
        e("report.break.break_levels", "table string", |a| Ok(ln(report::break_::break_levels(a[0].table(), a[1].str())?))),
        e("report.break.running_total", "table string", |a| {
            Ok(ls(report::break_::running_total(a[0].table(), a[1].str())?))
        }),
        e("report.page.breaks", "list:string int string", |a| {
            Ok(ln(report::page::breaks(&strs(&a[0]), a[1].int(), a[2].str())?))
        }),
        e("report.page.numbers", "list:string int string", |a| {
            Ok(ln(report::page::numbers(&strs(&a[0]), a[1].int(), a[2].str())?))
        }),
        e("report.page.carry", "list:string list:int", |a| Ok(t(report::page::carry(&strs(&a[0]), &longs(&a[1]))?))),
        e("report.format.blank_repeats", "table string", |a| Ok(t(report::format::blank_repeats(a[0].table(), a[1].str())?))),
        e("report.format.display_width", "string", |a| Ok(n(report::format::display_width(a[0].str())?))),
        e("report.format.fit", "string int enum enum", |a| {
            Ok(s(report::format::fit(a[0].str(), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("report.format.amount", "string int enum bool bool", |a| {
            Ok(s(report::format::amount(a[0].str(), a[1].int(), a[2].int(), a[3].bool(), a[4].bool())?))
        }),
    ]
}
