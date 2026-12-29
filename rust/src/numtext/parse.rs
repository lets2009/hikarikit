//! 数字のゆれを読む（`numtext.parse.*`）。

use crate::com_error_detail::Look;
use crate::bizcore::error_codes as bec;
use crate::numtext::error_codes as ec;
use super::core::*;
use crate::bizcore::{big_round_div, parse_err, range_msg, Big, Res};

const TEXT_MAX: usize = 100; // 読み取りの文字列の長さの上限（コードポイント。超えたら !PARSE）
const RUN_INT_MAX: usize = 18; // 数字の並び 1 つの整数部の桁数の上限
const RUN_FRAC_AMT: usize = 6; // parse_amount の数字の並び 1 つの小数部の桁数の上限
const RUN_FRAC_FIXED: usize = 18; // parse_fixed の小数部の桁数の上限
const SPACES: [char; 2] = [' ', '　'];
const SIGN_CHARS: &str = "-+▲△";
const NEG_MARKS: &str = "-▲△";

fn trim_sp(s: &str) -> &str {
    s.trim_matches(&SPACES[..])
}

fn ltrim_sp(s: &str) -> &str {
    s.trim_start_matches(&SPACES[..])
}

fn rtrim_sp(s: &str) -> &str {
    s.trim_end_matches(&SPACES[..])
}

fn first_char(s: &str) -> Option<char> {
    s.chars().next()
}

fn drop_first(s: &str) -> &str {
    let mut it = s.chars();
    it.next();
    it.as_str()
}

/// 符号・かっこ・通貨記号・円 を取り除いて (本体, 負か) を返す。読めなければ !PARSE
fn strip_wrappers(text: &str) -> Res<(String, bool)> {
    if text.chars().count() > TEXT_MAX {
        return Err(parse_err("文字列が長すぎます").with_code(ec::TEXT_TOO_LONG));
    }
    let half = to_half(text);
    let mut t = trim_sp(&half);
    let mut signs: Vec<char> = Vec::new();
    if t.len() >= 2 && t.starts_with('(') && t.ends_with(')') {
        signs.push('(');
        t = trim_sp(&t[1..t.len() - 1]);
    }
    if let Some(c) = first_char(t) {
        if SIGN_CHARS.contains(c) {
            signs.push(c);
            t = ltrim_sp(drop_first(t));
        }
    }
    let mut cur = false;
    if let Some(r) = t.strip_prefix('¥') {
        cur = true;
        t = ltrim_sp(r);
    }
    if let Some(c) = first_char(t) {
        if SIGN_CHARS.contains(c) {
            signs.push(c);
            t = ltrim_sp(drop_first(t));
        }
    }
    if let Some(r) = t.strip_suffix('円') {
        if cur {
            return Err(parse_err("¥ と 円 が両方あります").with_code(ec::CURRENCY_MARK_CONFLICT));
        }
        t = rtrim_sp(r);
    }
    if signs.len() > 1 {
        return Err(parse_err("符号が 2 つあります").with_code(ec::TOO_MANY_SIGNS));
    }
    let neg = signs.first().is_some_and(|&c| c == '(' || NEG_MARKS.contains(c));
    Ok((t.to_string(), neg))
}

fn is_dig(c: char) -> bool {
    c.is_ascii_digit()
}

/// s の pos から数字の並び（桁区切り・小数点あり）を読む。(終わり, 整数部, 小数部) 。読めなければ None。
/// 正規表現 (?:[0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(?:\.[0-9]+)? と同じ（最長の桁区切りの組を先に取る）
fn match_num(s: &[char], pos: usize) -> Option<(usize, String, String)> {
    let mut r = 0;
    while pos + r < s.len() && is_dig(s[pos + r]) {
        r += 1;
    }
    if r == 0 {
        return None;
    }
    let mut end = pos + r;
    let mut ip: String = s[pos..end].iter().collect();
    if r <= 3 {
        let mut k = end;
        let mut groups = 0;
        let mut acc = ip.clone();
        while k + 4 <= s.len() && s[k] == ',' && is_dig(s[k + 1]) && is_dig(s[k + 2]) && is_dig(s[k + 3]) {
            acc.push(s[k + 1]);
            acc.push(s[k + 2]);
            acc.push(s[k + 3]);
            k += 4;
            groups += 1;
        }
        if groups >= 1 {
            end = k;
            ip = acc;
        }
    }
    let mut fp = String::new();
    if end + 1 < s.len() && s[end] == '.' && is_dig(s[end + 1]) {
        let mut k = end + 1;
        while k < s.len() && is_dig(s[k]) {
            k += 1;
        }
        fp = s[end + 1..k].iter().collect();
        end = k;
    }
    Some((end, ip, fp))
}

/// 数字の並び → (整数部と小数部をつなげた整数, 小数部の桁数)。桁数の上限超過は over に記録（あとで !RANGE）
fn num_value(ip: &str, fp: &str, frac_max: usize, over: &mut bool) -> (Big, usize) {
    if ip.len() > RUN_INT_MAX || fp.len() > frac_max {
        *over = true;
        return (Big::zero(), 0);
    }
    (Big::parse_digits(&format!("{}{}", ip, fp)).unwrap_or_default(), fp.len())
}

fn small_unit(c: char) -> Option<i64> {
    match c {
        '千' => Some(3),
        '百' => Some(2),
        '十' => Some(1),
        _ => None,
    }
}

fn big_unit(c: char) -> Option<i64> {
    match c {
        '兆' => Some(3),
        '億' => Some(2),
        '万' => Some(1),
        _ => None,
    }
}

fn bpow(k: i64) -> Big {
    Big::pow10(k as usize)
}

fn signed(v: Big, neg: bool, limit: i64) -> Res<i64> {
    if v >= Big::from_i64(limit) {
        return Err(range_msg("範囲の外です").with_code(ec::VALUE_OUT_OF_RANGE));
    }
    Ok(v.to_i64().map_or(0, |x| if neg { -x } else { x }))
}

/// 数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。形が読めなければ !PARSE、scale が 0〜9 の外は !INVALID、
/// 10^18 以上・桁数の上限（整数部 18 桁・小数部 18 桁）超過は !RANGE
pub fn fixed(text: &str, scale: i64, rounding: i64) -> Res<i64> {
    fixed_body(text, scale, rounding)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_PARSE_FIXED, &[&text, &scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fixed_body(text: &str, scale: i64, rounding: i64) -> Res<i64> {
    let mode = round_mode(rounding)?;
    if !(0..=9).contains(&scale) {
        return Err(crate::bizcore::invalid("小数点以下の桁数が 0〜9 の外です").with_code(bec::BAD_DIGITS));
    }
    let (body, neg) = strip_wrappers(text)?;
    let br: Vec<char> = body.chars().collect();
    let (end, ip, fp) = match match_num(&br, 0) {
        Some(t) if t.0 == br.len() => t,
        _ => return Err(parse_err("数字として読めません").with_code(ec::NOT_A_NUMBER)),
    };
    let mut over = false;
    let (u, f) = num_value(&ip, &fp, RUN_FRAC_FIXED, &mut over);
    let _ = end;
    if over {
        return Err(range_msg("桁数が多すぎます").with_code(ec::TOO_MANY_DIGITS));
    }
    let v = big_round_div(&(&u * &bpow(scale)), &bpow(f as i64), mode)?;
    signed(v, neg, FIXED_LIMIT)
}

/// 数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。
/// 読めなければ !PARSE。10^15 以上・桁数の上限超過は !RANGE。小数点以下は数字の並び 1 つにつき 6 桁まで
pub fn amount(text: &str, rounding: i64) -> Res<i64> {
    amount_body(text, rounding)
        .map_err(|e| e.look(crate::numtext::error_codes::LOOK_PARSE_AMOUNT, &[&text, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn amount_body(text: &str, rounding: i64) -> Res<i64> {
    let mode = round_mode(rounding)?;
    let (body, neg) = strip_wrappers(text)?;
    if body.is_empty() {
        return Err(parse_err("数字がありません").with_code(ec::NOT_A_NUMBER));
    }
    let b: Vec<char> = body.chars().collect();
    let mut over = false;
    let k_scale = bpow(RUN_FRAC_AMT as i64);
    // 数字の並び（無ければ None）を 10^6 倍の整数にしたもの
    let num_at = |pos: usize, over: &mut bool| -> (Option<Big>, usize) {
        match match_num(&b, pos) {
            None => (None, pos),
            Some((end, ip, fp)) => {
                let (u, f) = num_value(&ip, &fp, RUN_FRAC_AMT, over);
                (Some(&u * &bpow((RUN_FRAC_AMT - f) as i64)), end)
            }
        }
    };
    let n = b.len();
    let mut pos = 0;
    let mut last_big = 4;
    let mut total = Big::zero();
    loop {
        let mut sec = Big::zero();
        let mut last_small = 4;
        let mut any_term = false;
        loop {
            let (num, p) = num_at(pos, &mut over);
            pos = p;
            if pos < n {
                if let Some(o) = small_unit(b[pos]) {
                    if o >= last_small {
                        return Err(parse_err("単位の順序が不正です").with_code(ec::BAD_UNIT_ORDER));
                    }
                    let m = num.unwrap_or_else(|| k_scale.clone());
                    sec = &sec + &(&m * &bpow(o));
                    last_small = o;
                    pos += 1;
                    any_term = true;
                    continue;
                }
            }
            if let Some(nm) = num {
                sec = &sec + &nm;
                any_term = true;
            }
            break;
        }
        if !any_term {
            return Err(parse_err("数字がありません").with_code(ec::NOT_A_NUMBER));
        }
        if pos < n {
            if let Some(o) = big_unit(b[pos]) {
                if o >= last_big {
                    return Err(parse_err("単位の順序が不正です").with_code(ec::BAD_UNIT_ORDER));
                }
                total = &total + &(&sec * &bpow(4 * o));
                last_big = o;
                pos += 1;
                if pos == n {
                    break;
                }
                continue;
            }
        }
        total = &total + &sec;
        if pos != n {
            return Err(parse_err("読めない文字があります").with_code(ec::NOT_A_NUMBER));
        }
        break;
    }
    if over {
        return Err(range_msg("桁数が多すぎます").with_code(ec::TOO_MANY_DIGITS));
    }
    let v = big_round_div(&total, &k_scale, mode)?;
    signed(v, neg, AMOUNT_LIMIT)
}
