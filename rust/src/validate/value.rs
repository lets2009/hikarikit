//! 値の検査（`validate.value.*`）。

use crate::com_error_detail::Look;
use crate::bizcore::{invalid, Res};
use crate::com_error_codes as com;
use crate::validate::error_codes as ec;
use crate::dates_calc::base as dc;
use crate::dates_text;
use crate::migrate::{atoi, dec_cmp, is_dig, read_number};

/// t（sep で区切る YYYY?MM?DD。sep が空なら YYYYMMDD）を年月日にする。形・日付の誤りは None
pub(super) fn date_parts(t: &str, sep: &str) -> Option<(i64, i64, i64)> {
    let r: Vec<char> = t.chars().collect();
    let sub = |a: usize, b: usize| -> String { r[a..b].iter().collect() };
    let (y, mo, d);
    if !sep.is_empty() {
        let sr = sep.chars().next()?;
        if r.len() != 10 || r[4] != sr || r[7] != sr {
            return None;
        }
        (y, mo, d) = (sub(0, 4), sub(5, 7), sub(8, 10));
    } else {
        if r.len() != 8 {
            return None;
        }
        (y, mo, d) = (sub(0, 4), sub(4, 6), sub(6, 8));
    }
    if !(is_dig(&y) && is_dig(&mo) && is_dig(&d)) {
        return None;
    }
    let (yi, mi, di) = (atoi(&y), atoi(&mo), atoi(&d));
    if yi < 1 || !(1..=12).contains(&mi) || di < 1 || di > dc::dim(yi, mi) {
        return None;
    }
    Some((yi, mi, di))
}

const ATEXT: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+/=?^_`{|}~.-";
const ALNUM: &str = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789";

fn between(o: u32, a: u32, b: u32) -> bool {
    o >= a && o <= b
}

fn class_matches(bit: i64, o: u32) -> bool {
    match bit {
        1 => between(o, 0x30, 0x39),
        2 => between(o, 0x41, 0x5A),
        4 => between(o, 0x61, 0x7A),
        8 => between(o, 0x21, 0x7E) && !(between(o, 0x30, 0x39) || between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A)),
        16 => o == 0x20,
        32 => between(o, 0x30A1, 0x30F6) || o == 0x30FB || o == 0x30FC,
        64 => between(o, 0x3041, 0x3096) || o == 0x30FC,
        128 => between(o, 0xFF61, 0xFF9F),
        256 => o == 0x3000,
        512 => between(o, 0xFF10, 0xFF19) || between(o, 0xFF21, 0xFF3A) || between(o, 0xFF41, 0xFF5A),
        _ => between(o, 0x4E00, 0x9FFF) || between(o, 0x3400, 0x4DBF) || o == 0x3005 || o == 0x3006,
    }
}

const CLASS_BITS: [i64; 11] = [1, 2, 4, 8, 16, 32, 64, 128, 256, 512, 1024];

#[derive(Clone, Copy)]
pub(super) struct MaskItem {
    lit: bool,
    ch: char,
}

pub(super) fn mask_parse(mask: &str) -> Res<Vec<MaskItem>> {
    let r: Vec<char> = mask.chars().collect();
    let mut out = Vec::new();
    let mut i = 0;
    while i < r.len() {
        let c = r[i];
        if c == '\\' {
            if i + 1 >= r.len() {
                return Err(invalid("不正な値です").with_code(ec::BAD_MASK));
            }
            out.push(MaskItem { lit: true, ch: r[i + 1] });
            i += 2;
        } else {
            out.push(MaskItem { lit: !"9AaZN*K".contains(c), ch: c });
            i += 1;
        }
    }
    Ok(out)
}

fn mask_ok(it: MaskItem, c: char) -> bool {
    if it.lit {
        return c == it.ch;
    }
    let o = c as u32;
    match it.ch {
        '9' => between(o, 0x30, 0x39),
        'A' => between(o, 0x41, 0x5A),
        'a' => between(o, 0x61, 0x7A),
        'Z' => between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A),
        'N' => between(o, 0x30, 0x39) || between(o, 0x41, 0x5A) || between(o, 0x61, 0x7A),
        '*' => true,
        _ => between(o, 0x30A1, 0x30F6) || o == 0x30FB || o == 0x30FC, // K
    }
}

/// 日付の読み取り（和暦・漢数字なども）で読めるか
fn date_ok(t: &str) -> bool {
    dates_text::parse_date(t).is_ok()
}

fn drop_sign(t: &str) -> &str {
    t.strip_prefix('+').or_else(|| t.strip_prefix('-')).unwrap_or(t)
}

pub(super) fn is_integer_inner(t: &str) -> bool {
    let body = drop_sign(t);
    is_dig(body) && body.len() <= 38
}

pub(super) fn is_decimal_inner(t: &str, prec: i64, scale: i64) -> Res<bool> {
    if !(1..=38).contains(&prec) || scale < 0 || scale > prec {
        return Err(invalid("不正な値です").with_code(ec::BAD_DECIMAL_SPEC));
    }
    let body = drop_sign(t);
    let (ip, fp, dot) = match body.find('.') {
        Some(i) => (&body[..i], &body[i + 1..], true),
        None => (body, "", false),
    };
    if !is_dig(ip) || (dot && !is_dig(fp)) {
        return Ok(false);
    }
    let ip = ip.trim_start_matches('0');
    Ok(fp.len() as i64 <= scale && ip.len() as i64 <= prec - scale)
}

pub(super) fn is_date_inner(t: &str, mode: i64) -> Res<bool> {
    if !(0..=2).contains(&mode) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    if mode == 2 {
        return Ok(date_ok(t));
    }
    if date_parts(t, "-").is_some() {
        return Ok(true);
    }
    if mode == 1 {
        if date_parts(t, "/").is_some() {
            return Ok(true);
        }
        return Ok(date_parts(t, "").is_some());
    }
    Ok(false)
}

pub(super) fn is_time_inner(t: &str, mode: i64) -> Res<bool> {
    if !(0..=2).contains(&mode) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    let r: Vec<char> = t.chars().collect();
    let n = if mode == 2 { 8 } else { 5 };
    if r.len() != n || r[2] != ':' || (mode == 2 && r[5] != ':') {
        return Ok(false);
    }
    let sub = |a: usize, b: usize| -> String { r[a..b].iter().collect() };
    let (hh, mm) = (sub(0, 2), sub(3, 5));
    let ss = if mode == 2 { sub(6, 8) } else { "00".to_string() };
    if !(is_dig(&hh) && is_dig(&mm) && is_dig(&ss)) {
        return Ok(false);
    }
    let (h, mi, s) = (atoi(&hh), atoi(&mm), atoi(&ss));
    if mode == 1 && h == 24 {
        return Ok(mi == 0);
    }
    Ok(h <= 23 && mi <= 59 && s <= 59)
}

pub(super) fn is_year_month_inner(t: &str) -> bool {
    let r: Vec<char> = t.chars().collect();
    let sub = |a: usize, b: usize| -> String { r[a..b].iter().collect() };
    if r.len() != 7 || r[4] != '-' || !is_dig(&sub(0, 4)) || !is_dig(&sub(5, 7)) {
        return false;
    }
    let mo = atoi(&sub(5, 7));
    atoi(&sub(0, 4)) >= 1 && (1..=12).contains(&mo)
}

pub(super) fn is_postal_inner(t: &str, mode: i64) -> Res<bool> {
    if !(0..=1).contains(&mode) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    let r: Vec<char> = t.chars().collect();
    let sub = |a: usize, b: usize| -> String { r[a..b].iter().collect() };
    if r.len() == 8 && r[3] == '-' {
        return Ok(is_dig(&sub(0, 3)) && is_dig(&sub(4, 8)));
    }
    Ok(mode == 1 && r.len() == 7 && is_dig(t))
}

fn all_in(set: &str, s: &str) -> bool {
    s.chars().all(|c| set.contains(c))
}

pub(super) fn is_email_inner(t: &str, mode: i64) -> Res<bool> {
    if !(0..=1).contains(&mode) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    if t.chars().count() > 254 || t.matches('@').count() != 1 {
        return Ok(false);
    }
    let i = t.find('@').unwrap_or(0);
    let (local, domain) = (&t[..i], &t[i + 1..]);
    let ln = local.chars().count();
    if !(1..=64).contains(&ln) || !all_in(ATEXT, local) {
        return Ok(false);
    }
    if mode == 0 && (local.starts_with('.') || local.ends_with('.') || local.contains("..")) {
        return Ok(false);
    }
    let labels: Vec<&str> = domain.split('.').collect();
    if labels.len() < 2 {
        return Ok(false);
    }
    let allowed = format!("{}-", ALNUM);
    for lb in &labels {
        let n = lb.chars().count();
        if !(1..=63).contains(&n) || lb.starts_with('-') || lb.ends_with('-') || !all_in(&allowed, lb) {
            return Ok(false);
        }
    }
    Ok(!is_dig(labels[labels.len() - 1]))
}

pub(super) fn is_charset_inner(t: &str, cl: i64) -> Res<bool> {
    if !(1..=2047).contains(&cl) {
        return Err(invalid("不正な値です").with_code(ec::BAD_CHARSET_CLASSES));
    }
    let bits: Vec<i64> = CLASS_BITS.iter().copied().filter(|b| cl & b != 0).collect();
    Ok(t.chars().all(|c| bits.iter().any(|&b| class_matches(b, c as u32))))
}

pub(super) fn matches_mask_inner(t: &str, mask: &str) -> Res<bool> {
    let mk = mask_parse(mask)?;
    if mk.is_empty() {
        return Err(invalid("不正な値です").with_code(ec::BAD_MASK));
    }
    let r: Vec<char> = t.chars().collect();
    if r.len() != mk.len() {
        return Ok(false);
    }
    Ok(mk.iter().zip(r.iter()).all(|(it, &c)| mask_ok(*it, c)))
}

/// 整数の形か調べる
pub fn is_integer(t: &str) -> Res<bool> {
    Ok(is_integer_inner(t))
}

/// DECIMAL(全体の桁数, 小数点以下)に収まる小数の形か調べる
pub fn is_decimal(t: &str, prec: i64, scale: i64) -> Res<bool> {
    is_decimal_body(t, prec, scale)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_DECIMAL, &[&t, &prec, &scale]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_decimal_body(t: &str, prec: i64, scale: i64) -> Res<bool> {
    is_decimal_inner(t, prec, scale)
}

/// 日付の形か調べる。mode 0 YYYY-MM-DD・1 YYYY/MM/DD・YYYYMMDD も・2 和暦・漢数字なども
pub fn is_date(t: &str, mode: i64) -> Res<bool> {
    is_date_body(t, mode).map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_DATE, &[&t, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_date_body(t: &str, mode: i64) -> Res<bool> {
    is_date_inner(t, mode)
}

/// 時刻の形か調べる
pub fn is_time(t: &str, mode: i64) -> Res<bool> {
    is_time_body(t, mode).map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_TIME, &[&t, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_time_body(t: &str, mode: i64) -> Res<bool> {
    is_time_inner(t, mode)
}

/// 年月（YYYY-MM）の形か調べる
pub fn is_year_month(t: &str) -> Res<bool> {
    Ok(is_year_month_inner(t))
}

/// 郵便番号の形か調べる（存在は調べない）
pub fn is_postal(t: &str, mode: i64) -> Res<bool> {
    is_postal_body(t, mode).map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_POSTAL, &[&t, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_postal_body(t: &str, mode: i64) -> Res<bool> {
    is_postal_inner(t, mode)
}

/// メールアドレスの形か調べる
pub fn is_email(t: &str, mode: i64) -> Res<bool> {
    is_email_body(t, mode).map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_EMAIL, &[&t, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_email_body(t: &str, mode: i64) -> Res<bool> {
    is_email_inner(t, mode)
}

/// 使える文字の種類だけでできているか調べる
pub fn is_charset(t: &str, classes: i64) -> Res<bool> {
    is_charset_body(t, classes)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_IS_CHARSET, &[&t, &classes]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_charset_body(t: &str, classes: i64) -> Res<bool> {
    is_charset_inner(t, classes)
}

/// 型（マスク）に合うか調べる（999-9999 など）
pub fn matches_mask(t: &str, mask: &str) -> Res<bool> {
    matches_mask_body(t, mask)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_MATCHES_MASK, &[&t, &mask]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn matches_mask_body(t: &str, mask: &str) -> Res<bool> {
    matches_mask_inner(t, mask)
}

/// 2 つの数を比べる（-1・0・1）
pub fn compare_decimal(a: &str, b: &str) -> Res<i64> {
    compare_decimal_body(a, b)
        .map_err(|e| e.look(crate::validate::error_codes::LOOK_VALUE_COMPARE_DECIMAL, &[&a, &b]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn compare_decimal_body(a: &str, b: &str) -> Res<i64> {
    Ok(dec_cmp(&read_number(a, 0)?, &read_number(b, 0)?) as i64)
}
