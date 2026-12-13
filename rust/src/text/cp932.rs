//! CP932（Windows の Shift_JIS）で表せない文字の検出。
//!
//! 「表せる」とは、Shift_JIS で保存して読み戻しても同じ文字に戻ること。
//! 〜（波ダッシュ U+301C）や −（マイナス U+2212）は Shift_JIS に変換できるように見えて、
//! Windows で読み戻すと ～ や － に化ける。これらも「表せない」として扱い、
//! [`to_cp932_safe`] で化けない字に置き換えられる。

use super::cp932_table::BITS_BASE64;
use std::sync::OnceLock;

/// 化けやすい 7 文字と、その置き換え先
const UNSAFE: [char; 7] = ['〜', '−', '‖', '¢', '£', '¬', '—'];
const SAFE: [char; 7] = ['～', '－', '∥', '￠', '￡', '￢', '―'];

/// base64 を復号する（自前。空白と末尾の `=` は無視）
fn decode_base64(s: &str) -> Vec<u8> {
    let mut out = Vec::with_capacity(s.len() / 4 * 3);
    let mut acc = 0u32;
    let mut bits = 0u32;
    for b in s.bytes() {
        let v = match b {
            b'A'..=b'Z' => b - b'A',
            b'a'..=b'z' => b - b'a' + 26,
            b'0'..=b'9' => b - b'0' + 52,
            b'+' => 62,
            b'/' => 63,
            _ => continue,
        };
        acc = (acc << 6) | u32::from(v);
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits) as u8);
            acc &= (1 << bits) - 1;
        }
    }
    out
}

fn bits() -> &'static [u8] {
    static BITS: OnceLock<Vec<u8>> = OnceLock::new();
    BITS.get_or_init(|| decode_base64(BITS_BASE64))
}

/// そのコードポイントを CP932 で表せるか（U+0000〜U+FFFF だけ。それより上は false）
pub fn is_cp932_char(code_point: u32) -> bool {
    if code_point > 0xFFFF {
        return false;
    }
    bits()
        .get((code_point >> 3) as usize)
        .is_some_and(|b| b & (1 << (code_point & 7)) != 0)
}

/// 全部 CP932 で表せるなら true
pub fn is_cp932(s: &str) -> bool {
    find_non_cp932(s).is_none()
}

/// CP932 で表せない最初の文字の位置（コードポイント単位・0 始まり）。無ければ `None`
pub fn find_non_cp932(s: &str) -> Option<usize> {
    s.chars().position(|c| !is_cp932_char(c as u32))
}

/// 化けやすい 7 文字（〜 − ‖ ¢ £ ¬ —）を、CP932 で表せる字（～ － ∥ ￠ ￡ ￢ ―）に置き換える
pub fn to_cp932_safe(s: &str) -> String {
    s.chars()
        .map(|c| match UNSAFE.iter().position(|&u| u == c) {
            Some(k) => SAFE[k],
            None => c,
        })
        .collect()
}
