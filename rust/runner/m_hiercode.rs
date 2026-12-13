//! hiercode モジュール（hikarikit::hiercode）の関数の表。自動生成の骨組み（gen_rust_b.py）から作った。

use crate::m_bizcore::{strs};
use crate::m_out::*;
use crate::proto::Entry;
use hikarikit::hiercode;

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("hiercode.code.validate", "string string", |a| Ok(b(hiercode::code::validate(a[0].str(), a[1].str())?))),
        e("hiercode.code.level", "string string", |a| Ok(n(hiercode::code::level(a[0].str(), a[1].str())?))),
        e("hiercode.code.segments", "string string", |a| Ok(ls(hiercode::code::segments(a[0].str(), a[1].str())?))),
        e("hiercode.code.join", "list:string string", |a| Ok(s(hiercode::code::join(&strs(&a[0]), a[1].str())?))),
        e("hiercode.code.parent", "string string", |a| Ok(os(hiercode::code::parent(a[0].str(), a[1].str())?))),
        e("hiercode.code.ancestors", "string string", |a| Ok(ls(hiercode::code::ancestors(a[0].str(), a[1].str())?))),
        e("hiercode.code.is_ancestor", "string string string", |a| {
            Ok(b(hiercode::code::is_ancestor(a[0].str(), a[1].str(), a[2].str())?))
        }),
        e("hiercode.code.sort", "list:string string", |a| Ok(ls(hiercode::code::sort(&strs(&a[0]), a[1].str())?))),
        e("hiercode.code.to_table", "list:string string", |a| Ok(t(hiercode::code::to_table(&strs(&a[0]), a[1].str())?))),
        e("hiercode.code.from_table", "table string", |a| Ok(t(hiercode::code::from_table(a[0].table(), a[1].str())?))),
        e("hiercode.code.next_sibling", "list:string string string enum", |a| {
            Ok(s(hiercode::code::next_sibling(&strs(&a[0]), a[1].str(), a[2].str(), a[3].int())?))
        }),
    ]
}
