//! コード変換表モジュール（hikarikit::codemap）の関数の表。

use crate::m_bizcore::strs;
use crate::proto::{escape, format_table, Entry};
use hikarikit::codemap::map;

fn list(xs: &[String]) -> String {
    xs.iter().map(|x| escape(x)).collect::<Vec<_>>().join("|")
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("codemap.map.apply", "string table string", |a| {
            Ok(escape(&map::apply(a[0].str(), a[1].table(), a[2].str())?))
        }),
        e("codemap.map.apply_all", "list:string table string", |a| {
            Ok(list(&map::apply_all(&strs(&a[0]), a[1].table(), a[2].str())?))
        }),
        e("codemap.map.apply_column", "table int table string", |a| {
            Ok(format_table(&map::apply_column(a[0].table(), a[1].int(), a[2].table(), a[3].str())?))
        }),
        e("codemap.map.check", "table string", |a| Ok(format_table(&map::check(a[0].table(), a[1].str())?))),
        e("codemap.map.compose", "table table string", |a| {
            Ok(format_table(&map::compose(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("codemap.map.find_cycles", "table string", |a| {
            Ok(format_table(&map::find_cycles(a[0].table(), a[1].str())?))
        }),
        e("codemap.map.invert", "table string", |a| Ok(format_table(&map::invert(a[0].table(), a[1].str())?))),
        e("codemap.map.many_to_one", "table string", |a| {
            Ok(format_table(&map::many_to_one(a[0].table(), a[1].str())?))
        }),
        e("codemap.map.normalize_key", "string int", |a| {
            Ok(escape(&map::normalize_key(a[0].str(), a[1].int())?))
        }),
        e("codemap.map.one_to_many", "table string", |a| {
            Ok(format_table(&map::one_to_many(a[0].table(), a[1].str())?))
        }),
        e("codemap.map.unmapped", "list:string table string", |a| {
            Ok(list(&map::unmapped(&strs(&a[0]), a[1].table(), a[2].str())?))
        }),
        e("codemap.map.unused", "list:string table string", |a| {
            Ok(list(&map::unused(&strs(&a[0]), a[1].table(), a[2].str())?))
        }),
    ]
}
