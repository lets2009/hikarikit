//! 突合モジュール（hikarikit::tsugo）の関数の表。

use crate::proto::{format_table, Entry, E, Val};
use hikarikit::tsugo::{self, MatchRow, TsugoError};

impl From<TsugoError> for E {
    fn from(e: TsugoError) -> E {
        E::invalid(e.message().to_string())
    }
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("tsugo.match.reconcile", "table table string", |a| {
            let rows = tsugo::reconcile(a[0].table(), a[1].table(), a[2].str())?;
            Ok(format_table(&rows.iter().map(|r| r.to_list()).collect::<Vec<_>>()))
        }),
        e("tsugo.match.summary", "table", |a| {
            let rows: Vec<MatchRow> = a[0]
                .table()
                .iter()
                .map(|r| MatchRow::new(r.first().map(String::as_str).unwrap_or(""), 0, 0, ""))
                .collect();
            Ok(tsugo::summary(&rows)?)
        }),
        e("tsugo.combination.find", "list:long long string", |a| {
            let amounts: Vec<i64> = a[0].list().iter().map(Val::int).collect();
            let idx = tsugo::find(&amounts, a[1].int(), a[2].str())?;
            Ok(idx.iter().map(|i| i.to_string()).collect::<Vec<_>>().join("|"))
        }),
    ]
}
