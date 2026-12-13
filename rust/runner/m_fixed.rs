//! 固定長モジュール（hikarikit::fixed）の関数の表。

use crate::proto::{escape, format_bytes, format_table, Entry};
use hikarikit::fixed::{pad, record, width};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("fixed.width.byte_length", "string enum", |a| Ok(width::byte_length(a[0].str(), a[1].int())?.to_string())),
        e("fixed.width.fits", "string long enum", |a| {
            Ok(width::fits(a[0].str(), a[1].int(), a[2].int())?.to_string())
        }),
        e("fixed.width.truncate", "string long enum", |a| {
            Ok(escape(&width::truncate_to(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("fixed.pad.ljust", "string long string enum enum", |a| {
            Ok(escape(&pad::ljust(a[0].str(), a[1].int(), a[2].str(), a[3].int(), a[4].int())?))
        }),
        e("fixed.pad.rjust", "string long string enum enum", |a| {
            Ok(escape(&pad::rjust(a[0].str(), a[1].int(), a[2].str(), a[3].int(), a[4].int())?))
        }),
        e("fixed.pad.zero_pad", "long long enum", |a| {
            Ok(escape(&pad::zero_pad(a[0].int(), a[1].int(), a[2].int())?))
        }),
        e("fixed.record.record_length", "string", |a| Ok(record::record_length(a[0].str())?.to_string())),
        e("fixed.record.split", "string string", |a| Ok(format_table(&record::split(a[0].str(), a[1].str())?))),
        e("fixed.record.split_hex", "bytes string", |a| {
            Ok(format_table(&record::split_hex(a[0].bytes(), a[1].str())?))
        }),
        e("fixed.record.join_hex", "string table", |a| {
            Ok(format_bytes(&record::join_hex(a[0].str(), a[1].table())?))
        }),
        e("fixed.record.join", "string table", |a| Ok(escape(&record::join(a[0].str(), a[1].table())?))),
    ]
}
