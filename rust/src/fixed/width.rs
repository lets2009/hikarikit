//! 項目の幅（`fixed.width.*`）。

use super::*;

/// CP932 に直したときのバイト数。other は CP932 に無い文字の扱い: 0 エラー（!INVALID@位置）・1 1 バイトと数える・2 2 バイトと数える
pub fn byte_length(s: &str, other: i64) -> Res<i64> {
    other_ok(other)?;
    let cs: Vec<char> = s.chars().collect();
    Ok(bytes_len(&cs, other)? as i64)
}

/// width バイトに収まるか。width が負は !INVALID・100000 超は !RANGE
pub fn fits(s: &str, width: i64, other: i64) -> Res<bool> {
    other_ok(other)?;
    width_arg(width)?;
    let cs: Vec<char> = s.chars().collect();
    Ok(bytes_len(&cs, other)? as i64 <= width)
}

/// width バイトに収まる先頭の部分（全角を半分に切らない）
pub fn truncate_to(s: &str, width: i64, other: i64) -> Res<String> {
    other_ok(other)?;
    width_arg(width)?;
    let cs: Vec<char> = s.chars().collect();
    Ok(truncate(&cs, width as usize, other)?.iter().collect())
}
