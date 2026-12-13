//! 文字の検査モジュール（hikarikit::text_check）の関数の表。

use crate::proto::{escape, Entry};
use hikarikit::text_check::{clean, kind};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("text_check.kind.is_zenkaku_kana", "string int", |a| {
            Ok(kind::is_zenkaku_kana(a[0].str(), a[1].int())?.to_string())
        }),
        e("text_check.kind.is_hankaku_kana", "string int", |a| {
            Ok(kind::is_hankaku_kana(a[0].str(), a[1].int())?.to_string())
        }),
        e("text_check.kind.is_hiragana", "string int", |a| {
            Ok(kind::is_hiragana(a[0].str(), a[1].int())?.to_string())
        }),
        e("text_check.kind.is_alnum", "string enum", |a| Ok(kind::is_alnum(a[0].str(), a[1].int())?.to_string())),
        e("text_check.kind.is_digits", "string enum", |a| Ok(kind::is_digits(a[0].str(), a[1].int())?.to_string())),
        e("text_check.kind.find_platform_dependent", "string", |a| {
            Ok(kind::find_platform_dependent(a[0].str())?.to_string())
        }),
        e("text_check.kind.jis_level", "string", |a| Ok(kind::jis_level(a[0].str())?.to_string())),
        e("text_check.kind.is_jis_x0208", "string int bool", |a| {
            Ok(kind::is_jis_x0208(a[0].str(), a[1].int(), a[2].bool())?.to_string())
        }),
        e("text_check.kind.find_nonbmp", "string", |a| Ok(kind::find_nonbmp(a[0].str())?.to_string())),
        e("text_check.kind.count_nonbmp", "string", |a| Ok(kind::count_nonbmp(a[0].str())?.to_string())),
        e("text_check.kind.find_control", "string int", |a| {
            Ok(kind::find_control(a[0].str(), a[1].int())?.to_string())
        }),
        e("text_check.kind.is_postal_code", "string enum", |a| {
            Ok(kind::is_postal_code(a[0].str(), a[1].int())?.to_string())
        }),
        e("text_check.kind.format_postal_code", "string bool", |a| {
            Ok(escape(&kind::format_postal_code(a[0].str(), a[1].bool())?))
        }),
        e("text_check.kind.is_email", "string bool", |a| Ok(kind::is_email(a[0].str(), a[1].bool())?.to_string())),
        e("text_check.kind.is_kana_name", "string enum enum", |a| {
            Ok(kind::is_kana_name(a[0].str(), a[1].int(), a[2].int())?.to_string())
        }),
        e("text_check.clean.trim", "string enum enum", |a| {
            Ok(escape(&clean::trim(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("text_check.clean.squeeze_spaces", "string enum enum", |a| {
            Ok(escape(&clean::squeeze_spaces(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("text_check.clean.normalize_newline", "string enum", |a| {
            Ok(escape(&clean::normalize_newline(a[0].str(), a[1].int())?))
        }),
        e("text_check.clean.has_bom", "string", |a| Ok(clean::has_bom(a[0].str())?.to_string())),
        e("text_check.clean.strip_bom", "string", |a| Ok(escape(&clean::strip_bom(a[0].str())?))),
        e("text_check.clean.add_bom", "string", |a| Ok(escape(&clean::add_bom(a[0].str())?))),
        e("text_check.clean.remove_control", "string int", |a| {
            Ok(escape(&clean::remove_control(a[0].str(), a[1].int())?))
        }),
    ]
}
