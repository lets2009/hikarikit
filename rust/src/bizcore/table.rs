//! 表・文字の部品。

use super::error::{shape_err, Res};

/// 表の各行の列の数が ncols のどれかでなければ、表の形の誤り（実行役では !PROTOCOL）。行を上から順に確かめる
pub fn need_columns(rows: &[Vec<String>], ncols: &[usize]) -> Res<()> {
    for r in rows {
        if !ncols.contains(&r.len()) {
            return Err(shape_err("表の列の数が違います"));
        }
    }
    Ok(())
}

/// 全角の英数字・記号（U+FF01〜U+FF5E）と全角の空白（U+3000）だけを半角にする（NFKC は使わない）
pub fn fullwidth_ascii_to_half(s: &str) -> String {
    s.chars()
        .map(|c| match c {
            '\u{FF01}'..='\u{FF5E}' => char::from_u32(c as u32 - 0xFEE0).unwrap_or(c),
            '\u{3000}' => ' ',
            _ => c,
        })
        .collect()
}
