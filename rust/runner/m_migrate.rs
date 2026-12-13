//! データ移行の変換モジュール（hikarikit::migrate）の関数の表。

use crate::m_bizcore::strs;
use crate::proto::{escape, format_table, Entry};
use hikarikit::migrate::{convert, value};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("migrate.convert.apply", "table table string", |a| {
            Ok(format_table(&convert::apply(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("migrate.convert.apply_column", "table int string list:string string", |a| {
            Ok(format_table(&convert::apply_column(a[0].table(), a[1].int(), a[2].str(), &strs(&a[3]), a[4].str())?))
        }),
        e("migrate.convert.check_defs", "table int", |a| {
            Ok(convert::check_defs(a[0].table(), a[1].int())?.to_string())
        }),
        e("migrate.convert.errors", "table table string", |a| {
            Ok(format_table(&convert::errors(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("migrate.convert.find_overflow", "table table string", |a| {
            Ok(format_table(&convert::find_overflow(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("migrate.convert.kinds", "", |_| {
            Ok(convert::kinds()?.iter().map(|x| escape(x)).collect::<Vec<_>>().join("|"))
        }),
        e("migrate.convert.value", "string string list:string", |a| {
            Ok(escape(&convert::value(a[0].str(), a[1].str(), &strs(&a[2]))?))
        }),
        e("migrate.value.fit_decimal", "string int int enum", |a| {
            Ok(escape(&value::fit_decimal(a[0].str(), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("migrate.value.fit_int", "string int bool", |a| {
            Ok(escape(&value::fit_int(a[0].str(), a[1].int(), a[2].bool())?))
        }),
        e("migrate.value.fit_text", "string int enum enum", |a| {
            Ok(escape(&value::fit_text(a[0].str(), a[1].int(), a[2].int(), a[3].int())?))
        }),
        e("migrate.value.is_blank", "string", |a| Ok(value::is_blank_value(a[0].str())?.to_string())),
        e("migrate.value.length", "string enum", |a| Ok(value::length(a[0].str(), a[1].int())?.to_string())),
        e("migrate.value.pad", "string int string enum", |a| {
            Ok(escape(&value::pad(a[0].str(), a[1].int(), a[2].str(), a[3].int())?))
        }),
        e("migrate.value.parse_bool", "string", |a| {
            Ok(match value::parse_bool_value(a[0].str())? {
                Some(b) => b.to_string(),
                None => "!NULL".to_string(),
            })
        }),
        e("migrate.value.parse_number", "string enum", |a| {
            Ok(escape(&value::parse_number(a[0].str(), a[1].int())?))
        }),
        e("migrate.value.set_scale", "string int enum", |a| {
            Ok(escape(&value::set_scale(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("migrate.value.split_part", "string string int", |a| {
            Ok(escape(&value::split_part(a[0].str(), a[1].str(), a[2].int())?))
        }),
        e("migrate.value.substr", "string int int", |a| {
            Ok(escape(&value::substr(a[0].str(), a[1].int(), a[2].int())?))
        }),
    ]
}
