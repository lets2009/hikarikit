//! 按分・単価モジュール（hikarikit::allocate）の関数の表。

use crate::m_bizcore::{longs, strs};
use crate::proto::{escape, format_table, Entry};
use hikarikit::allocate::{average, price, split};

fn list(xs: &[i64]) -> String {
    xs.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("allocate.split.by_ratio", "long list:long enum", |a| {
            Ok(list(&split::by_ratio(a[0].int(), &longs(&a[1]), a[2].int())?))
        }),
        e("allocate.split.equal", "long int enum", |a| {
            Ok(list(&split::equal(a[0].int(), a[1].int(), a[2].int())?))
        }),
        e("allocate.split.discount", "list:long long enum", |a| {
            Ok(list(&split::discount(&longs(&a[0]), a[1].int(), a[2].int())?))
        }),
        e("allocate.split.tax_to_lines", "list:long int enum enum", |a| {
            Ok(format_table(&split::tax_to_lines(&longs(&a[0]), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("allocate.price.line_total", "string string enum", |a| {
            Ok(price::line_total(a[0].str(), a[1].str(), a[2].int())?.to_string())
        }),
        e("allocate.price.apply_rate", "long string enum", |a| {
            Ok(price::apply_rate(a[0].int(), a[1].str(), a[2].int())?.to_string())
        }),
        e("allocate.price.discount", "long enum string enum", |a| {
            Ok(price::discount(a[0].int(), a[1].int(), a[2].str(), a[3].int())?.to_string())
        }),
        e("allocate.price.margin_to_markup", "string int enum", |a| {
            Ok(escape(&price::margin_to_markup(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("allocate.price.markup_to_margin", "string int enum", |a| {
            Ok(escape(&price::markup_to_margin(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("allocate.price.price_from_cost", "long enum string enum", |a| {
            Ok(price::price_from_cost(a[0].int(), a[1].int(), a[2].str(), a[3].int())?.to_string())
        }),
        e("allocate.average.weighted", "list:string list:string int enum", |a| {
            Ok(escape(&average::weighted(&strs(&a[0]), &strs(&a[1]), a[2].int(), a[3].int())?))
        }),
        e("allocate.average.moving", "table int enum", |a| {
            Ok(format_table(&average::moving(a[0].table(), a[1].int(), a[2].int())?))
        }),
        e("allocate.average.total", "table string int enum", |a| {
            Ok(strings_list(&average::total(a[0].table(), a[1].str(), a[2].int(), a[3].int())?))
        }),
    ]
}

fn strings_list(xs: &[String]) -> String {
    xs.iter().map(|x| escape(x)).collect::<Vec<_>>().join("|")
}
