//! 差分の抽出モジュール（hikarikit::delta）の関数の表。

use crate::proto::{format_table, Entry};
use hikarikit::delta::diff;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("delta.diff.added", "table table string", |a| {
            Ok(format_table(&diff::added(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("delta.diff.changed_columns", "table table string", |a| {
            Ok(format_table(&diff::changed_columns(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("delta.diff.changed_rows", "table table string", |a| {
            Ok(format_table(&diff::changed_rows(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("delta.diff.deleted", "table table string", |a| {
            Ok(format_table(&diff::deleted(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("delta.diff.diff", "table table string", |a| {
            Ok(format_table(&diff::diff(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("delta.diff.is_same", "table table string", |a| {
            Ok(diff::is_same(a[0].table(), a[1].table(), a[2].str())?.to_string())
        }),
        e("delta.diff.summary", "table table string", |a| {
            Ok(diff::summary(a[0].table(), a[1].table(), a[2].str())?.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|"))
        }),
    ]
}
