//! 移行の照合モジュール（hikarikit::reconcile_totals）の関数の表。

use crate::m_bizcore::strs;
use crate::proto::{escape, format_table, Entry};
use hikarikit::reconcile_totals::total;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("reconcile_totals.total.block_hashes", "table int string", |a| {
            Ok(format_table(&total::block_hashes(a[0].table(), a[1].int(), a[2].str())?))
        }),
        e("reconcile_totals.total.column_hash", "table int string", |a| {
            Ok(escape(&total::column_hash(a[0].table(), a[1].int(), a[2].str())?))
        }),
        e("reconcile_totals.total.column_hash_ordered", "table int string", |a| {
            Ok(escape(&total::column_hash_ordered(a[0].table(), a[1].int(), a[2].str())?))
        }),
        e("reconcile_totals.total.column_sum", "table int string", |a| {
            Ok(escape(&total::column_sum(a[0].table(), a[1].int(), a[2].str())?))
        }),
        e("reconcile_totals.total.compare_totals", "table table", |a| {
            Ok(format_table(&total::compare_totals(a[0].table(), a[1].table())?))
        }),
        e("reconcile_totals.total.control_totals", "table string string", |a| {
            Ok(format_table(&total::control_totals(a[0].table(), a[1].str(), a[2].str())?))
        }),
        e("reconcile_totals.total.group_totals", "table int int string", |a| {
            Ok(format_table(&total::group_totals(a[0].table(), a[1].int(), a[2].int(), a[3].str())?))
        }),
        e("reconcile_totals.total.row_hash", "list:string string", |a| {
            Ok(escape(&total::row_hash(&strs(&a[0]), a[1].str())?))
        }),
        e("reconcile_totals.total.sha256_hex", "string", |a| Ok(escape(&total::sha256_hex(a[0].str())?))),
        e("reconcile_totals.total.table_hash", "table string", |a| {
            Ok(escape(&total::table_hash(a[0].table(), a[1].str())?))
        }),
        e("reconcile_totals.total.table_hash_ordered", "table string", |a| {
            Ok(escape(&total::table_hash_ordered(a[0].table(), a[1].str())?))
        }),
        e("reconcile_totals.total.unmatched_rows", "table table string", |a| {
            Ok(format_table(&total::unmatched_rows(a[0].table(), a[1].table(), a[2].str())?))
        }),
    ]
}
