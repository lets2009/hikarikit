//! 名寄せモジュール（hikarikit::nayose）の関数の表。

use crate::proto::{escape, format_table, Entry, E};
use hikarikit::nayose::{self, NayoseError};

impl From<NayoseError> for E {
    fn from(e: NayoseError) -> E {
        E::invalid(e.message().to_string())
    }
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("nayose.nayose.normalize_text", "string int", |a| {
            Ok(escape(&nayose::normalize_text(a[0].str(), a[1].i32()?)?))
        }),
        e("nayose.nayose.normalize_company", "string int enum", |a| {
            Ok(escape(&nayose::normalize_company(a[0].str(), a[1].i32()?, a[2].i32()?)?))
        }),
        e("nayose.nayose.company_parts", "string", |a| {
            let p = nayose::company_parts(a[0].str());
            Ok(format_table(&[vec![p.kind.to_string(), p.position.to_string(), p.body]]))
        }),
        e("nayose.nayose.normalize_person", "string int", |a| {
            Ok(escape(&nayose::normalize_person(a[0].str(), a[1].i32()?)?))
        }),
        e("nayose.nayose.normalize_kana", "string int", |a| {
            Ok(escape(&nayose::normalize_kana(a[0].str(), a[1].i32()?)?))
        }),
        e("nayose.nayose.normalize_address", "string int", |a| {
            Ok(escape(&nayose::normalize_address(a[0].str(), a[1].i32()?)?))
        }),
        e("nayose.nayose.standard_kanji", "string", |a| Ok(escape(&nayose::standard_kanji(a[0].str())))),
    ]
}
