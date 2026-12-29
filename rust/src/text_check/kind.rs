//! 文字の検査（`text_check.kind.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::text_check::error_codes as ec;
use super::*;
use crate::encoding::cp932;

fn zkana(o: u32) -> bool {
    (0x30A1..=0x30FA).contains(&o) || (0x30FC..=0x30FE).contains(&o) // 中黒 U+30FB は含めない
}

fn hkana(o: u32) -> bool {
    (0xFF66..=0xFF9F).contains(&o)
}

fn hira(o: u32) -> bool {
    (0x3041..=0x3096).contains(&o) || o == 0x309D || o == 0x309E || o == 0x30FC
}

fn alnum_ch(o: u32, width: i64, letters: bool) -> bool {
    let half = (0x30..=0x39).contains(&o) || (letters && ((0x41..=0x5A).contains(&o) || (0x61..=0x7A).contains(&o)));
    let full = (0xFF10..=0xFF19).contains(&o)
        || (letters && ((0xFF21..=0xFF3A).contains(&o) || (0xFF41..=0xFF5A).contains(&o)));
    match width {
        0 => half,
        1 => full,
        _ => half || full,
    }
}

/// CP932 の 2 バイトのコード（無い・1 バイト文字は None）
fn code(c: char) -> Option<u32> {
    let b = cp932::encode_char(c)?;
    if b.len() != 2 {
        return None;
    }
    Some((b[0] as u32) << 8 | b[1] as u32)
}

fn level(c: char) -> i64 {
    let u = c as u32;
    if u < 0x80 || (0xFF61..=0xFF9F).contains(&u) {
        return 0;
    }
    let cd = match code(c) {
        Some(cd) => cd as i64,
        None => return -1,
    };
    let (lead, trail) = (cd >> 8, cd & 0xFF);
    let base = if lead <= 0x9F { 0x81 } else { 0xC1 };
    let mut row = (lead - base) * 2 + 1;
    if trail >= 0x9F {
        row += 1;
    }
    match row {
        1..=8 => 1,
        16..=47 => 2,
        48..=84 => 3,
        _ => 4,
    }
}

fn is_invisible(o: u32) -> bool {
    matches!(o, 0xAD | 0x061C | 0x180E | 0xFEFF)
        || (0x200B..=0x200F).contains(&o)
        || (0x202A..=0x202E).contains(&o)
        || (0x2060..=0x2064).contains(&o)
        || (0x2066..=0x206F).contains(&o)
}

pub(super) fn is_ctl(o: u32, flags: i64) -> bool {
    if flags & 1 != 0 && ((o <= 0x1F && !matches!(o, 9 | 10 | 13)) || o == 0x7F || (0x80..=0x9F).contains(&o)) {
        return true;
    }
    if flags & 2 != 0 && matches!(o, 9 | 10 | 13) {
        return true;
    }
    if flags & 4 != 0 && is_invisible(o) {
        return true;
    }
    flags & 8 != 0
        && ((0xE000..=0xF8FF).contains(&o) || (0xF0000..=0xFFFFD).contains(&o) || (0x100000..=0x10FFFD).contains(&o))
}

fn all_digits(s: &[char]) -> bool {
    s.iter().all(|c| c.is_ascii_digit())
}

fn postal_digits(s: &str, style: i64) -> Res<Option<Vec<char>>> {
    if !(0..=2).contains(&style) {
        return Err(invalid("形の番号が不正です").with_code(com::BAD_ENUM));
    }
    let r: Vec<char> = s.chars().collect();
    let d: Vec<char> = if r.len() == 8 && r[3] == '-' && (style == 0 || style == 2) {
        r[..3].iter().chain(r[4..].iter()).copied().collect()
    } else if r.len() == 7 && (style == 1 || style == 2) {
        r
    } else {
        return Ok(None);
    };
    Ok(if all_digits(&d) { Some(d) } else { None })
}

const ATEXT: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~";
const LABEL_SET: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-";

/// 全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す
pub fn is_zenkaku_kana(s: &str, flags: i64) -> Res<bool> {
    is_zenkaku_kana_body(s, flags)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_ZENKAKU_KANA, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_zenkaku_kana_body(s: &str, flags: i64) -> Res<bool> {
    flags_ok(flags, 3)?;
    if s.is_empty() {
        return Ok(false);
    }
    for c in s.chars() {
        let o = c as u32;
        if zkana(o) || (flags & 1 != 0 && (o == SPACE_FULL || o == SPACE_HALF)) || (flags & 2 != 0 && o == 0x30FB) {
            continue;
        }
        return Ok(false);
    }
    Ok(true)
}

/// 全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）
pub fn is_hankaku_kana(s: &str, flags: i64) -> Res<bool> {
    is_hankaku_kana_body(s, flags)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_HANKAKU_KANA, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_hankaku_kana_body(s: &str, flags: i64) -> Res<bool> {
    flags_ok(flags, 7)?;
    if s.is_empty() {
        return Ok(false);
    }
    for c in s.chars() {
        let o = c as u32;
        if hkana(o)
            || (flags & 1 != 0 && o == SPACE_HALF)
            || (flags & 2 != 0 && o == 0xFF65)
            || (flags & 4 != 0 && (0xFF61..=0xFF64).contains(&o))
        {
            continue;
        }
        return Ok(false);
    }
    Ok(true)
}

/// 全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）
pub fn is_hiragana(s: &str, flags: i64) -> Res<bool> {
    is_hiragana_body(s, flags)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_HIRAGANA, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_hiragana_body(s: &str, flags: i64) -> Res<bool> {
    flags_ok(flags, 3)?;
    if s.is_empty() {
        return Ok(false);
    }
    for c in s.chars() {
        let o = c as u32;
        if hira(o) || (flags & 1 != 0 && (o == SPACE_FULL || o == SPACE_HALF)) || (flags & 2 != 0 && o == 0x30FB) {
            continue;
        }
        return Ok(false);
    }
    Ok(true)
}

fn is_alnum_impl(s: &str, width: i64, letters: bool) -> Res<bool> {
    if !(0..=2).contains(&width) {
        return Err(invalid("幅の番号が不正です").with_code(com::BAD_ENUM));
    }
    if s.is_empty() {
        return Ok(false);
    }
    Ok(s.chars().all(|c| alnum_ch(c as u32, width, letters)))
}

/// 英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも
pub fn is_alnum(s: &str, width: i64) -> Res<bool> {
    is_alnum_body(s, width).map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_ALNUM, &[&s, &width]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_alnum_body(s: &str, width: i64) -> Res<bool> {
    is_alnum_impl(s, width, true)
}

/// 数字だけ。width は is_alnum と同じ
pub fn is_digits(s: &str, width: i64) -> Res<bool> {
    is_digits_body(s, width).map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_DIGITS, &[&s, &width]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_digits_body(s: &str, width: i64) -> Res<bool> {
    is_alnum_impl(s, width, false)
}

/// 機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ -1
pub fn find_platform_dependent(s: &str) -> Res<i64> {
    for (i, c) in s.chars().enumerate() {
        if let Some(cd) = code(c) {
            if matches!(cd >> 8, 0x87 | 0xFA | 0xFB | 0xFC) {
                return Ok(i as i64);
            }
        }
    }
    Ok(-1)
}

/// 1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・-1 CP932 に無い。
/// 1 文字でなければ !INVALID
pub fn jis_level(ch: &str) -> Res<i64> {
    jis_level_body(ch).map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_JIS_LEVEL, &[&ch]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn jis_level_body(ch: &str) -> Res<i64> {
    let mut it = ch.chars();
    match (it.next(), it.next()) {
        (Some(c), None) => Ok(level(c)),
        _ => Err(invalid("1 文字ではありません").with_code(ec::NOT_ONE_CHAR)),
    }
}

/// 全部が JIS X 0208 の字。max_level 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。
/// single_byte が true なら半角（ASCII・半角カナ）も許す
pub fn is_jis_x0208(s: &str, max_level: i64, single_byte: bool) -> Res<bool> {
    is_jis_x0208_body(s, max_level, single_byte)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_JIS_X0208, &[&s, &max_level, &single_byte]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_jis_x0208_body(s: &str, max_level: i64, single_byte: bool) -> Res<bool> {
    if max_level != 1 && max_level != 2 {
        return Err(invalid("水準が不正です").with_code(ec::BAD_LEVEL));
    }
    if s.is_empty() {
        return Ok(false);
    }
    for c in s.chars() {
        match level(c) {
            0 => {
                if !single_byte {
                    return Ok(false);
                }
            }
            1 | 2 => {}
            3 => {
                if max_level < 2 {
                    return Ok(false);
                }
            }
            _ => return Ok(false),
        }
    }
    Ok(true)
}

/// U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ -1
pub fn find_nonbmp(s: &str) -> Res<i64> {
    Ok(s.chars().position(|c| c as u32 >= 0x10000).map_or(-1, |i| i as i64))
}

/// U+10000 以上の字の数
pub fn count_nonbmp(s: &str) -> Res<i64> {
    Ok(s.chars().filter(|&c| c as u32 >= 0x10000).count() as i64)
}

/// flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ -1
pub fn find_control(s: &str, flags: i64) -> Res<i64> {
    find_control_body(s, flags)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_FIND_CONTROL, &[&s, &flags]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_control_body(s: &str, flags: i64) -> Res<i64> {
    flags_ok(flags, 15)?;
    Ok(s.chars().position(|c| is_ctl(c as u32, flags)).map_or(-1, |i| i as i64))
}

/// 半角数字 3 桁＋4 桁。style 0 123-4567・1 1234567・2 どちらでも。実在は調べない
pub fn is_postal_code(s: &str, style: i64) -> Res<bool> {
    is_postal_code_body(s, style)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_POSTAL_CODE, &[&s, &style]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_postal_code_body(s: &str, style: i64) -> Res<bool> {
    Ok(postal_digits(s, style)?.is_some())
}

/// どちらの形も受けて、hyphen が true なら 123-4567、false なら 1234567。形が違えば !INVALID
pub fn format_postal_code(s: &str, hyphen: bool) -> Res<String> {
    format_postal_code_body(s, hyphen)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_FORMAT_POSTAL_CODE, &[&s, &hyphen]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_postal_code_body(s: &str, hyphen: bool) -> Res<String> {
    let d = postal_digits(s, 2)?.ok_or_else(|| invalid("郵便番号の形ではありません").with_code(ec::BAD_POSTAL_FORMAT))?;
    if hyphen {
        let a: String = d[..3].iter().collect();
        let b: String = d[3..].iter().collect();
        return Ok(format!("{}-{}", a, b));
    }
    Ok(d.iter().collect())
}

/// 実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す
pub fn is_email(s: &str, legacy: bool) -> Res<bool> {
    if s.matches('@').count() != 1 || s.chars().count() > 254 {
        return Ok(false);
    }
    let i = s.find('@').unwrap_or(0);
    let (local, domain): (Vec<char>, Vec<char>) = (s[..i].chars().collect(), s[i + 1..].chars().collect());
    // 全体が 254 文字以内で local が 1 文字以上なので、domain は 252 文字以内（253 の上限は検査不要）
    if local.is_empty() || local.len() > 64 || domain.is_empty() {
        return Ok(false);
    }
    if local.iter().any(|&c| c != '.' && !ATEXT.contains(c)) {
        return Ok(false);
    }
    let ls: String = local.iter().collect();
    if !legacy && (local[0] == '.' || local[local.len() - 1] == '.' || ls.contains("..")) {
        return Ok(false);
    }
    let dom: String = domain.iter().collect();
    let labels: Vec<&str> = dom.split('.').collect();
    if labels.len() < 2 {
        return Ok(false);
    }
    for lb in &labels {
        let lr: Vec<char> = lb.chars().collect();
        if lr.is_empty() || lr.len() > 63 || lr[0] == '-' || lr[lr.len() - 1] == '-' {
            return Ok(false);
        }
        if lr.iter().any(|&c| !LABEL_SET.contains(c)) {
            return Ok(false);
        }
    }
    let last: Vec<char> = labels[labels.len() - 1].chars().collect();
    Ok(!all_digits(&last))
}

/// カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。
/// sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも
pub fn is_kana_name(s: &str, kind: i64, sep: i64) -> Res<bool> {
    is_kana_name_body(s, kind, sep)
        .map_err(|e| e.look(crate::text_check::error_codes::LOOK_KIND_IS_KANA_NAME, &[&s, &kind, &sep]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_kana_name_body(s: &str, kind: i64, sep: i64) -> Res<bool> {
    if !(0..=2).contains(&kind) || !(0..=2).contains(&sep) {
        return Err(invalid("種類・区切りの番号が不正です").with_code(com::BAD_ENUM));
    }
    let ok: fn(u32) -> bool = [zkana, hkana, hira][kind as usize];
    let part = |p: &[char]| !p.is_empty() && p.iter().all(|&c| ok(c as u32));
    let rs: Vec<char> = s.chars().collect();
    let spaces: Vec<usize> = rs
        .iter()
        .enumerate()
        .filter(|(_, &c)| c as u32 == SPACE_HALF || c as u32 == SPACE_FULL)
        .map(|(i, _)| i)
        .collect();
    if spaces.is_empty() {
        return Ok((sep == 1 || sep == 2) && part(&rs));
    }
    if spaces.len() != 1 || sep == 1 {
        return Ok(false);
    }
    let i = spaces[0];
    Ok(part(&rs[..i]) && part(&rs[i + 1..]))
}
