//! 文字モジュール（hikarikit::text）の関数の表。

use crate::proto::{escape, format_bytes, Entry, E};
use hikarikit::text::{cp932, kana, zengin, TextError};

impl From<TextError> for E {
    fn from(e: TextError) -> E {
        E::code(format!("!INVALID@{}", e.index()), e.message().to_string())
    }
}

fn pos(p: Option<usize>) -> String {
    p.map_or("-1".to_string(), |i| i.to_string())
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("text.kana.to_hankaku", "string int", |a| {
            Ok(escape(&kana::to_hankaku(a[0].str(), a[1].flags())))
        }),
        e("text.kana.to_zenkaku", "string int", |a| {
            Ok(escape(&kana::to_zenkaku(a[0].str(), a[1].flags())))
        }),
        e("text.kana.hiragana_to_katakana", "string", |a| {
            Ok(escape(&kana::hiragana_to_katakana(a[0].str())))
        }),
        e("text.kana.katakana_to_hiragana", "string", |a| {
            Ok(escape(&kana::katakana_to_hiragana(a[0].str())))
        }),
        e("text.zengin.to_zengin", "string bool", |a| {
            Ok(escape(&zengin::to_zengin(a[0].str(), a[1].bool())?))
        }),
        e("text.zengin.to_zengin_bytes", "string bool", |a| {
            Ok(format_bytes(&zengin::to_zengin_bytes(a[0].str(), a[1].bool())?))
        }),
        e("text.zengin.account_name", "string bool", |a| {
            Ok(escape(&zengin::account_name(a[0].str(), a[1].bool())?))
        }),
        e("text.cp932.find_non_cp932", "string", |a| Ok(pos(cp932::find_non_cp932(a[0].str())))),
        e("text.cp932.is_cp932", "string", |a| Ok(cp932::is_cp932(a[0].str()).to_string())),
        e("text.cp932.to_cp932_safe", "string", |a| Ok(escape(&cp932::to_cp932_safe(a[0].str())))),
    ]
}
