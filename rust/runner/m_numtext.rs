//! 数値の読み書きモジュール（hikarikit::numtext）の関数の表。

use crate::proto::{escape, Entry};
use hikarikit::numtext::{fixed, format, kanji, parse};

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("numtext.parse.amount", "string enum", |a| {
            Ok(parse::amount(a[0].str(), a[1].int())?.to_string())
        }),
        e("numtext.parse.fixed", "string int enum", |a| {
            Ok(parse::fixed(a[0].str(), a[1].int(), a[2].int())?.to_string())
        }),
        e("numtext.kanji.parse", "string", |a| Ok(kanji::parse(a[0].str())?.to_string())),
        e("numtext.kanji.to_positional", "long", |a| Ok(escape(&kanji::to_positional(a[0].int())?))),
        e("numtext.format.fixed", "long int bool", |a| {
            Ok(escape(&format::fixed(a[0].int(), a[1].int(), a[2].bool())?))
        }),
        e("numtext.format.negative", "long enum", |a| Ok(escape(&format::negative(a[0].int(), a[1].int())?))),
        e("numtext.format.man_oku", "long enum", |a| Ok(escape(&format::man_oku(a[0].int(), a[1].int())?))),
        e("numtext.format.to_unit", "long enum int enum", |a| {
            Ok(format::to_unit(a[0].int(), a[1].int(), a[2].int(), a[3].int())?.to_string())
        }),
        e("numtext.format.from_unit", "long int enum enum", |a| {
            Ok(format::from_unit(a[0].int(), a[1].int(), a[2].int(), a[3].int())?.to_string())
        }),
        e("numtext.fixed.rescale", "long int int enum", |a| {
            Ok(fixed::rescale(a[0].int(), a[1].int(), a[2].int(), a[3].int())?.to_string())
        }),
    ]
}
