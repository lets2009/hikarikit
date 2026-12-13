//! 入力の検査モジュール（hikarikit::validate）の関数の表。

use crate::m_bizcore::strs;
use crate::proto::{format_table, Entry};
use hikarikit::validate::{rule, table, value};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("validate.rule.check_rules", "table", |a| Ok(rule::check_rules(a[0].table())?.to_string())),
        e("validate.rule.check_value", "string string list:string", |a| {
            Ok(rule::check_value(a[0].str(), a[1].str(), &strs(&a[2]))?.to_string())
        }),
        e("validate.rule.reasons", "", |_| Ok(format_table(&rule::reasons()?))),
        e("validate.table.check", "table table string", |a| {
            Ok(format_table(&table::check(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("validate.table.check_ref", "table list:string table list:string string", |a| {
            Ok(format_table(&table::check_ref(a[0].table(), &strs(&a[1]), a[2].table(), &strs(&a[3]), a[4].str())?))
        }),
        e("validate.table.check_rows", "table table string", |a| {
            Ok(format_table(&table::check_rows(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("validate.table.check_sum", "table table string", |a| {
            Ok(format_table(&table::check_sum(a[0].table(), a[1].table(), a[2].str())?))
        }),
        e("validate.table.find_duplicates", "table list:string string", |a| {
            Ok(format_table(&table::find_duplicates(a[0].table(), &strs(&a[1]), a[2].str())?))
        }),
        e("validate.table.summary", "table", |a| Ok(format_table(&table::summary(a[0].table())?))),
        e("validate.value.compare_decimal", "string string", |a| {
            Ok(value::compare_decimal(a[0].str(), a[1].str())?.to_string())
        }),
        e("validate.value.is_charset", "string int", |a| Ok(value::is_charset(a[0].str(), a[1].int())?.to_string())),
        e("validate.value.is_date", "string enum", |a| Ok(value::is_date(a[0].str(), a[1].int())?.to_string())),
        e("validate.value.is_decimal", "string int int", |a| {
            Ok(value::is_decimal(a[0].str(), a[1].int(), a[2].int())?.to_string())
        }),
        e("validate.value.is_email", "string enum", |a| Ok(value::is_email(a[0].str(), a[1].int())?.to_string())),
        e("validate.value.is_integer", "string", |a| Ok(value::is_integer(a[0].str())?.to_string())),
        e("validate.value.is_postal", "string enum", |a| Ok(value::is_postal(a[0].str(), a[1].int())?.to_string())),
        e("validate.value.is_time", "string enum", |a| Ok(value::is_time(a[0].str(), a[1].int())?.to_string())),
        e("validate.value.is_year_month", "string", |a| Ok(value::is_year_month(a[0].str())?.to_string())),
        e("validate.value.matches_mask", "string string", |a| {
            Ok(value::matches_mask(a[0].str(), a[1].str())?.to_string())
        }),
    ]
}
