//! 小数の一覧・固定小数の計算の部品（stats・ranking・aggregate・ratio・tree・bom・hiercode・report が使う）。
//!
//! 小数は「整数 ＋ 小数点以下の桁数」で持つ（浮動小数点は使わない）。一覧の中の値はいちばん桁数の多いものにそろえる（共通の桁数 S）。
//! 途中の計算は 64 ビットを超えてよい（多倍長 [`Big`]）。答え（と関数の決まった範囲）が 64 ビットに入るなら正しい答えを返す。
//! 手本は Python 版 `python/hikarikit/bizcore/scaled.py`。

use crate::bizcore::error_codes as ec;
use super::big::Big;
use super::decimal::{format_decimal_big, split_decimal};
use super::error::{invalid, invalid_w, range_msg, Res};
use super::num::{big_round_div, check_big, check_i128, check_round_mode};
use super::spec::Spec;
use std::cmp::Ordering;

/// 一覧の長さ・表の行数の上限
pub const N_MAX: usize = 100_000;
/// 小数 1 つの数字の個数の上限
pub const DIG_TOTAL: usize = 15;
/// 小数点以下の桁数の上限
pub const DIG_FRAC: usize = 9;
/// 共通の桁数にそろえた値の絶対値の上限（これ未満）
pub const SCALED_MAX: i64 = 1_000_000_000_000_000;

/// 答えの確かめ。|x| が 2^63−1 を超えたら !RANGE（i64 は −2^63 だけが外）
pub fn ck(x: i64) -> Res<i64> {
    check_i128(x as i128)
}

/// i128 の答えの確かめ
pub fn ck128(x: i128) -> Res<i64> {
    check_i128(x)
}

/// 多倍長の答えの確かめ
pub fn ck_big(x: &Big) -> Res<i64> {
    check_big(x)
}

/// 小数の文字列 → (整数, 小数点以下の桁数)。形の誤りは !INVALID、数字が 15 個・小数が 9 桁を超えれば !RANGE
pub fn parse_dec(s: &str) -> Res<(i64, usize)> {
    let (neg, ip, fp) = split_decimal(s).ok_or_else(|| invalid("小数ではありません").with_code(ec::NOT_DECIMAL))?;
    if ip.len() + fp.len() > DIG_TOTAL || fp.len() > DIG_FRAC {
        return Err(range_msg("小数の桁が多すぎます").with_code(ec::DECIMAL_TOO_LONG));
    }
    let mut v: i64 = 0;
    for c in ip.bytes().chain(fp.bytes()) {
        v = v * 10 + (c - b'0') as i64;
    }
    Ok((if neg { -v } else { v }, fp.len()))
}

/// spec の小数 → (整数, 桁数)。形・桁数の誤りは !INVALID@名前
pub fn s_dec(spec: &Spec, name: &str) -> Res<(i64, usize)> {
    parse_dec(spec.get(name).unwrap_or("")).map_err(|_| invalid_w(name, "小数の指定が不正です").with_code(ec::BAD_DECIMAL_SPEC))
}

/// 桁数 sc の整数 m を桁数 s（s >= sc）にそろえる。絶対値が 10^15 以上なら !RANGE
pub fn rescale(m: i64, sc: usize, s: usize) -> Res<i64> {
    let mut x = m;
    for _ in sc..s {
        x = x.checked_mul(10).ok_or_else(|| range_msg("値が大きすぎます").with_code(ec::VALUE_TOO_LARGE))?;
    }
    if x >= SCALED_MAX || x <= -SCALED_MAX {
        return Err(range_msg("値が大きすぎます").with_code(ec::VALUE_TOO_LARGE));
    }
    Ok(x)
}

/// 小数の文字列の一覧 → (共通の桁数にそろえた整数のリスト, S)。空の一覧は ([], 0)。件数が nmax を超えれば !RANGE
pub fn parse_dlist<S: AsRef<str>>(items: &[S], nmax: usize) -> Res<(Vec<i64>, usize)> {
    if items.is_empty() {
        return Ok((Vec::new(), 0));
    }
    let mut ps = Vec::with_capacity(items.len());
    for p in items {
        ps.push(parse_dec(p.as_ref())?);
    }
    if ps.len() > nmax {
        return Err(range_msg("件数が多すぎます").with_code(ec::TOO_MANY_ITEMS));
    }
    let s = ps.iter().map(|p| p.1).max().unwrap_or(0);
    let mut out = Vec::with_capacity(ps.len());
    for (m, sc) in ps {
        out.push(rescale(m, sc, s)?);
    }
    Ok((out, s))
}

/// 桁数 s の整数のリストを桁数 s2（>= s）にそろえる
pub fn realign(xs: &[i64], s: usize, s2: usize) -> Res<Vec<i64>> {
    xs.iter().map(|&x| rescale(x, s, s2)).collect()
}

/// 一覧の件数を確かめる（nmax を超えたら !RANGE）
pub fn need_list(n: usize, nmax: usize) -> Res<()> {
    if n > nmax {
        return Err(range_msg("件数が多すぎます").with_code(ec::TOO_MANY_ITEMS));
    }
    Ok(())
}

/// 表の行数を確かめる（nmax を超えたら !RANGE）
pub fn need_rows(n: usize, nmax: usize) -> Res<()> {
    if n > nmax {
        return Err(range_msg("行が多すぎます").with_code(ec::TOO_MANY_ROWS));
    }
    Ok(())
}

/// (整数, 桁数) → 小数の文字列
pub fn fmt_dec(m: i64, sc: usize) -> String {
    format_decimal_big(&Big::from_i64(m), sc, false)
}

/// 答えの書き出し。|m| が 2^63−1 を超えたら !RANGE
pub fn fmt_ans(m: i64, sc: usize) -> Res<String> {
    Ok(fmt_dec(ck(m)?, sc))
}

/// 端数処理の番号 0〜3（外は !INVALID）
pub fn p_mode(mode: i64) -> Res<i32> {
    check_round_mode(mode, false)
}

/// 小数点以下の桁数 0〜9（外は !INVALID）
pub fn p_digits(d: i64) -> Res<usize> {
    if !(0..=DIG_FRAC as i64).contains(&d) {
        return Err(invalid("桁数が 0〜9 ではありません").with_code(ec::BAD_DIGITS));
    }
    Ok(d as usize)
}

/// num ÷ den × 10^e（den > 0。e は負でもよい）を端数処理した整数（答えの確かめなし）
pub fn div_round_nock(num: &Big, den: &Big, e: i64, mode: i32) -> Res<Big> {
    if e >= 0 {
        big_round_div(&num.mul(&Big::pow10(e as usize)), den, mode)
    } else {
        big_round_div(num, &den.mul(&Big::pow10((-e) as usize)), mode)
    }
}

/// num ÷ den × 10^e を端数処理した整数。答えが 64 ビットに入らなければ !RANGE
pub fn div_round(num: &Big, den: &Big, e: i64, mode: i32) -> Res<i64> {
    ck_big(&div_round_nock(num, den, e, mode)?)
}

/// 値 num ÷ (den × 10^s_from)（den > 0）を、小数点以下 d 桁の整数（単位 10^-d）に端数処理する
pub fn scaled_div(num: &Big, den: &Big, s_from: i64, d: i64, mode: i32) -> Res<i64> {
    div_round(num, den, d - s_from, mode)
}

/// sqrt(W/D) × 10^e（W >= 0, D > 0, e >= 0）を端数処理した整数。整数の平方根で正確に。答えが 64 ビットに入らなければ !RANGE
pub fn sqrt_ratio_round(w: &Big, d: &Big, e: i64, mode: i32) -> Res<i64> {
    let x = w.mul(&Big::pow10((2 * e) as usize));
    let (q, _) = x.div_mod_floor(d);
    let mut r = q.isqrt().ok_or_else(|| invalid("負の数の平方根です").with_code(ec::NEGATIVE_SQRT))?;
    if mode == 0 {
        return ck_big(&r);
    }
    let exact = r.mul(&r).mul(d) == x;
    if mode == 2 {
        if !exact {
            r = r.add_i64(1);
        }
        return ck_big(&r);
    }
    let lhs = x.mul_i64(4);
    let t = r.shl(1).add_i64(1);
    let rhs = d.mul(&t.mul(&t));
    let c = lhs.cmp(&rhs);
    let up = if mode == 1 {
        c != Ordering::Less
    } else {
        c == Ordering::Greater || (c == Ordering::Equal && r.is_odd())
    };
    if up {
        r = r.add_i64(1);
    }
    ck_big(&r)
}
