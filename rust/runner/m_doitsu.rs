//! 同一判定モジュール（hikarikit::doitsu）の関数の表。

use crate::proto::{format_table, Entry, Val, E};
use hikarikit::doitsu::{self, DoitsuError};

impl From<DoitsuError> for E {
    fn from(e: DoitsuError) -> E {
        E::invalid(e.message().to_string())
    }
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("doitsu.score.pair", "list:string list:string string", |a| {
            let row = |v: &Val| v.list().iter().map(|x| x.str().to_string()).collect::<Vec<String>>();
            Ok(doitsu::score_pair(&row(&a[0]), &row(&a[1]), a[2].str())?.to_text())
        }),
        e("doitsu.cluster.group", "table string", |a| {
            let rows = doitsu::cluster_group(a[0].table(), a[1].str())?;
            Ok(format_table(&rows.iter().map(|r| r.to_list()).collect::<Vec<_>>()))
        }),
        e("doitsu.cluster.pairs", "table string", |a| {
            let rows = doitsu::cluster_pairs(a[0].table(), a[1].str())?;
            Ok(format_table(&rows.iter().map(|r| r.to_list()).collect::<Vec<_>>()))
        }),
    ]
}
