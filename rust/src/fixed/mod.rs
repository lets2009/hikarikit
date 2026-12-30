//! 固定長（fixed。説明書_固定長モジュール.md）: 項目の幅（CP932 のバイトで数える）・埋め・レコードの切り出しと組み立て。
//!
//! 位置・長さは CP932 のバイトで数える（全角＝2・半角＝1）。依存は bizcore・encoding（CP932 の表）。
//! 項目の定義（spec）は `名前:位置:長さ:種類` を `,` でつなぐ（種類 X 半角・M 全角・C 混在・9 数字・S 符号つき数字。名前が `_` で始まる項目は読み飛ばす）。
//! 関数 id `fixed.width.byte_length` → [`width::byte_length`]。手本は Python 版 python/hikarikit/fixed/。

pub mod error_codes;
pub mod pad;
pub mod record;
pub mod width;

use crate::com_error_codes as com;
use crate::fixed::error_codes as ec;
use crate::bizcore::{invalid, invalid_w, range_msg, Res};
use crate::encoding::cp932;

const MAX_WIDTH: i64 = 100_000; // 幅・レコードの長さの上限（バイト）
const MAX_FIELDS: usize = 1000;

fn bad_at(pos: usize) -> crate::bizcore::Error {
    invalid_w(&pos.to_string(), "").with_code(crate::fixed::error_codes::CHAR_NOT_IN_CP932)
}

fn char_width(c: char, other: i64, pos: usize) -> Res<usize> {
    match cp932::char_width(c) {
        Some(w) => Ok(w),
        None => {
            if other == 0 {
                return Err(bad_at(pos));
            }
            Ok(other as usize)
        }
    }
}

fn other_ok(other: i64) -> Res<()> {
    if !(0..=2).contains(&other) {
        return Err(invalid("CP932 に無い文字の扱いが不正です").with_code(com::BAD_ENUM));
    }
    Ok(())
}

fn width_arg(width: i64) -> Res<()> {
    if width < 0 {
        return Err(invalid("幅が負です").with_code(ec::BAD_WIDTH));
    }
    if width > MAX_WIDTH {
        return Err(range_msg("幅が大きすぎます").with_code(ec::WIDTH_TOO_LARGE));
    }
    Ok(())
}

fn bytes_len(s: &[char], other: i64) -> Res<usize> {
    let mut n = 0;
    for (i, &c) in s.iter().enumerate() {
        n += char_width(c, other, i)?;
    }
    Ok(n)
}

fn truncate(s: &[char], width: usize, other: i64) -> Res<&[char]> {
    let mut tot = 0;
    for (i, &c) in s.iter().enumerate() {
        let w = char_width(c, other, i)?;
        if tot + w > width {
            return Ok(&s[..i]);
        }
        tot += w;
    }
    Ok(s)
}
