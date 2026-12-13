//! 文字コードモジュール（hikarikit::encoding）の関数の表。

use crate::proto::{escape, format_bytes, Entry};
use hikarikit::encoding::{bom, convert, cp932, custom, ebcdic, utf16, utf8};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("encoding.convert.apply_replace_table", "string string", |a| {
            Ok(escape(&convert::apply_replace_table(a[0].str(), a[1].str())?))
        }),
        e("encoding.utf8.encode", "string", |a| Ok(format_bytes(&utf8::encode(a[0].str())?))),
        e("encoding.utf8.decode", "bytes", |a| Ok(escape(&utf8::decode(a[0].bytes())?))),
        e("encoding.utf8.is_valid", "bytes", |a| Ok(utf8::is_valid(a[0].bytes())?.to_string())),
        e("encoding.utf16.encode", "string enum bool", |a| {
            Ok(format_bytes(&utf16::encode(a[0].str(), a[1].int(), a[2].bool())?))
        }),
        e("encoding.utf16.decode", "bytes enum", |a| Ok(escape(&utf16::decode(a[0].bytes(), a[1].int())?))),
        e("encoding.bom.detect", "bytes", |a| Ok(escape(&bom::detect(a[0].bytes())?))),
        e("encoding.bom.strip", "bytes", |a| Ok(format_bytes(&bom::strip(a[0].bytes())?))),
        e("encoding.cp932.encode", "string enum string", |a| {
            Ok(format_bytes(&cp932::encode(a[0].str(), a[1].int(), a[2].str())?))
        }),
        e("encoding.cp932.find_unconvertible", "string string", |a| {
            Ok(cp932::find_unconvertible(a[0].str(), a[1].str())?.to_string())
        }),
        e("encoding.cp932.decode", "bytes enum", |a| Ok(escape(&cp932::decode(a[0].bytes(), a[1].int())?))),
        e("encoding.ebcdic.encode", "string enum enum", |a| {
            Ok(format_bytes(&ebcdic::encode(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("encoding.ebcdic.decode", "bytes enum enum", |a| {
            Ok(escape(&ebcdic::decode(a[0].bytes(), a[1].int(), a[2].int())?))
        }),
        e("encoding.ebcdic.find_unconvertible", "string enum", |a| {
            Ok(ebcdic::find_unconvertible(a[0].str(), a[1].int())?.to_string())
        }),
        e("encoding.ebcdic.is_valid", "bytes enum", |a| Ok(ebcdic::is_valid(a[0].bytes(), a[1].int())?.to_string())),
        e("encoding.custom.check_table", "string", |a| Ok(custom::check_table(a[0].str())?.to_string())),
        e("encoding.custom.encode", "string string enum", |a| {
            Ok(format_bytes(&custom::encode(a[0].str(), a[1].str(), a[2].int())?))
        }),
        e("encoding.custom.decode", "bytes string enum", |a| {
            Ok(escape(&custom::decode(a[0].bytes(), a[1].str(), a[2].int())?))
        }),
    ]
}
