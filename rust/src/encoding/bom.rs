//! BOM（`encoding.bom.*`）。

use super::*;

fn bom_kind(d: &[u8]) -> (&'static str, usize) {
    if d.starts_with(&[0xEF, 0xBB, 0xBF]) {
        ("utf8", 3)
    } else if d.starts_with(&[0xFF, 0xFE, 0x00, 0x00]) {
        ("utf32le", 4)
    } else if d.starts_with(&[0x00, 0x00, 0xFE, 0xFF]) {
        ("utf32be", 4)
    } else if d.starts_with(&[0xFF, 0xFE]) {
        ("utf16le", 2)
    } else if d.starts_with(&[0xFE, 0xFF]) {
        ("utf16be", 2)
    } else {
        ("none", 0)
    }
}

/// BOM の種類: utf8・utf16le・utf16be・utf32le・utf32be・none
pub fn detect(data: &[u8]) -> Res<String> {
    Ok(bom_kind(data).0.to_string())
}

/// 先頭の BOM を取り除く（無ければそのまま）
pub fn strip(data: &[u8]) -> Res<Vec<u8>> {
    Ok(data[bom_kind(data).1..].to_vec())
}
