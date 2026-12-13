//! CSV・TSV モジュール（hikarikit::csv）の関数の表。

use crate::proto::{escape, format_table, Entry};
use hikarikit::csv::{cell, line, sheet};

fn ints(xs: &[i64]) -> String {
    xs.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("csv.line.quote_field", "string enum enum", |a| {
            Ok(escape(&line::quote_field(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("csv.line.neutralize_formula", "string bool", |a| {
            Ok(escape(&line::neutralize_formula(a[0].str(), a[1].bool())?))
        }),
        e("csv.line.parse_record", "string enum", |a| {
            Ok(format_table(&line::parse_record(a[0].str(), a[1].int())?))
        }),
        e("csv.line.format_record", "table enum enum", |a| {
            Ok(escape(&line::format_record(a[0].table(), a[1].int(), a[2].int())?))
        }),
        e("csv.sheet.parse", "string enum bool", |a| {
            Ok(format_table(&sheet::parse(a[0].str(), a[1].int(), a[2].bool())?))
        }),
        e("csv.sheet.format", "table enum enum enum int", |a| {
            Ok(escape(&sheet::format(a[0].table(), a[1].int(), a[2].int(), a[3].int(), a[4].int())?))
        }),
        e("csv.sheet.detect_delimiter", "string", |a| Ok(sheet::detect_delimiter(a[0].str())?.to_string())),
        e("csv.sheet.record_count", "string enum", |a| {
            Ok(sheet::record_count(a[0].str(), a[1].int())?.to_string())
        }),
        e("csv.sheet.column_counts", "string enum", |a| Ok(ints(&sheet::column_counts(a[0].str(), a[1].int())?))),
        e("csv.sheet.check_columns", "string enum long", |a| {
            Ok(sheet::check_columns(a[0].str(), a[1].int(), a[2].int())?.to_string())
        }),
        e("csv.sheet.get_cell", "string enum long long", |a| {
            Ok(match sheet::get_cell(a[0].str(), a[1].int(), a[2].int(), a[3].int())? {
                Some(s) => escape(&s),
                None => "!NULL".to_string(),
            })
        }),
        e("csv.cell.column_to_number", "string", |a| Ok(cell::column_to_number(a[0].str())?.to_string())),
        e("csv.cell.number_to_column", "long", |a| Ok(escape(&cell::number_to_column(a[0].int())?))),
        e("csv.cell.parse_ref", "string", |a| Ok(ints(&cell::parse_ref(a[0].str())?))),
        e("csv.cell.format_ref", "long long enum", |a| {
            Ok(escape(&cell::format_ref(a[0].int(), a[1].int(), a[2].int())?))
        }),
        e("csv.cell.parse_range", "string", |a| Ok(ints(&cell::parse_range(a[0].str())?))),
    ]
}
