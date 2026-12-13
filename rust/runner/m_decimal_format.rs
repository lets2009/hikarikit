//! 10 進の形式モジュール（hikarikit::decimal_format）の関数の表。

use crate::proto::{format_bytes, Entry};
use hikarikit::decimal_format::{binary, packed, zoned};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("decimal_format.packed.encode", "long int bool enum enum", |a| {
            Ok(format_bytes(&packed::encode(a[0].int(), a[1].int(), a[2].bool(), a[3].int(), a[4].int())?))
        }),
        e("decimal_format.packed.decode", "bytes enum bool", |a| {
            Ok(packed::decode(a[0].bytes(), a[1].int(), a[2].bool())?.to_string())
        }),
        e("decimal_format.packed.is_valid", "bytes enum bool", |a| {
            Ok(packed::is_valid(a[0].bytes(), a[1].int(), a[2].bool())?.to_string())
        }),
        e("decimal_format.zoned.encode", "long int bool enum enum enum", |a| {
            Ok(format_bytes(&zoned::encode(
                a[0].int(),
                a[1].int(),
                a[2].bool(),
                a[3].int(),
                a[4].int(),
                a[5].int(),
            )?))
        }),
        e("decimal_format.zoned.decode", "bytes enum bool", |a| {
            Ok(zoned::decode(a[0].bytes(), a[1].int(), a[2].bool())?.to_string())
        }),
        e("decimal_format.zoned.is_valid", "bytes enum bool", |a| {
            Ok(zoned::is_valid(a[0].bytes(), a[1].int(), a[2].bool())?.to_string())
        }),
        e("decimal_format.binary.size", "int enum", |a| Ok(binary::size(a[0].int(), a[1].int())?.to_string())),
        e("decimal_format.binary.encode", "long int bool enum enum enum", |a| {
            Ok(format_bytes(&binary::encode(
                a[0].int(),
                a[1].int(),
                a[2].bool(),
                a[3].int(),
                a[4].int(),
                a[5].int(),
            )?))
        }),
        e("decimal_format.binary.decode", "bytes int bool enum enum bool", |a| {
            Ok(binary::decode(a[0].bytes(), a[1].int(), a[2].bool(), a[3].int(), a[4].int(), a[5].bool())?.to_string())
        }),
    ]
}
