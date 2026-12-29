//! 単価と数量・掛け率・値引き・利益率と値入率（`allocate.price.*`）。

use crate::com_error_detail::Look;
use crate::allocate::error_codes as ec;
use super::*;

/// 単価（小数の文字列）× 数量（小数の文字列）= 金額（円）。どちらも負でよい。|結果| ≥ 10^15 は !RANGE。
/// rounding: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型
pub fn line_total(unit_price: &str, quantity: &str, rounding: i64) -> Res<i64> {
    line_total_body(unit_price, quantity, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_LINE_TOTAL, &[&unit_price, &quantity, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn line_total_body(unit_price: &str, quantity: &str, rounding: i64) -> Res<i64> {
    let mode = check_enum(rounding, 4)?;
    let (p, sp) = parse_dec(unit_price, 18, 9)?;
    let (q, sq) = parse_dec(quantity, 18, 9)?;
    amount_ok(&round_div(&(&p * &q), &p10(sp + sq), mode)?)
}

/// 金額 × 掛け率（%の小数。7 掛けは 70）。rate は 0 以上（100 を超えてよい）、負は !INVALID。金額・結果は 10^15 未満
pub fn apply_rate(amount: i64, rate: &str, rounding: i64) -> Res<i64> {
    apply_rate_body(amount, rate, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_APPLY_RATE, &[&amount, &rate, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_rate_body(amount: i64, rate: &str, rounding: i64) -> Res<i64> {
    let mode = check_enum(rounding, 4)?;
    check_long_arg(amount)?;
    let (rv, s) = parse_dec(rate, 18, 9)?;
    if rv.sign() < 0 {
        return Err(invalid("掛け率が負です").with_code(ec::NEGATIVE_VALUE));
    }
    amount_ok(&bi(amount))?;
    amount_ok(&round_div(&(&bi(amount) * &rv), &(&bi(100) * &p10(s)), mode)?)
}

/// 値引き後の金額。kind 0 率: 値引き額 = 金額 × 率 ÷ 100 を rounding で丸める（率は 0〜100）。
/// kind 1 額: value は整数（小数点なし）で 0〜金額。金額が負・範囲外の値は !INVALID
pub fn discount(amount: i64, kind: i64, value: &str, rounding: i64) -> Res<i64> {
    discount_body(amount, kind, value, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_DISCOUNT, &[&amount, &kind, &value, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn discount_body(amount: i64, kind: i64, value: &str, rounding: i64) -> Res<i64> {
    check_enum(kind, 2)?;
    let mode = check_enum(rounding, 4)?;
    check_long_arg(amount)?;
    let (v, s) = parse_dec(value, 18, 9)?;
    if amount < 0 || v.sign() < 0 {
        return Err(invalid("金額・値が負です").with_code(ec::NEGATIVE_VALUE));
    }
    let mut dv = bi(0);
    if kind == 0 {
        if v > &bi(100) * &p10(s) {
            return Err(invalid("率が 100 を超えています").with_code(ec::DISCOUNT_RATE_OVER_100));
        }
    } else {
        if s != 0 || v > bi(amount) {
            return Err(invalid("値引きの額が不正です").with_code(ec::DISCOUNT_AMOUNT_INVALID));
        }
        dv = v.clone();
    }
    amount_ok(&bi(amount))?;
    if kind == 0 {
        dv = round_div(&(&bi(amount) * &v), &(&bi(100) * &p10(s)), mode)?;
    }
    Ok(amount - dv.to_i64().unwrap_or(0))
}

/// 利益率（%）→ 値入率（%）。値入率 = 利益率 ÷ (100 − 利益率) × 100。利益率 100 以上は !INVALID（負は可）。
/// 結果は小数点以下 scale 桁（0〜9）の文字列
pub fn margin_to_markup(margin: &str, scale: i64, rounding: i64) -> Res<String> {
    margin_to_markup_body(margin, scale, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_MARGIN_TO_MARKUP, &[&margin, &scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn margin_to_markup_body(margin: &str, scale: i64, rounding: i64) -> Res<String> {
    let mode = check_enum(rounding, 4)?;
    let (m, s) = parse_dec(margin, 18, 9)?;
    let hundred = &bi(100) * &p10(s);
    if !(0..=9).contains(&scale) || m >= hundred {
        return Err(invalid("桁数・利益率が不正です").with_code(ec::MARGIN_INVALID));
    }
    let scale = scale as usize;
    let num = &(&bi(100) * &m) * &p10(scale);
    fmt_dec_checked(&round_div(&num, &(&hundred - &m), mode)?, scale)
}

/// 値入率（%）→ 利益率（%）。利益率 = 値入率 ÷ (100 + 値入率) × 100。値入率が −100 以下は !INVALID
pub fn markup_to_margin(markup: &str, scale: i64, rounding: i64) -> Res<String> {
    markup_to_margin_body(markup, scale, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_MARKUP_TO_MARGIN, &[&markup, &scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn markup_to_margin_body(markup: &str, scale: i64, rounding: i64) -> Res<String> {
    let mode = check_enum(rounding, 4)?;
    let (u, s) = parse_dec(markup, 18, 9)?;
    let hundred = &bi(100) * &p10(s);
    let den = &hundred + &u;
    if !(0..=9).contains(&scale) || den.sign() <= 0 {
        return Err(invalid("桁数・値入率が不正です").with_code(ec::MARKUP_INVALID));
    }
    let scale = scale as usize;
    let num = &(&bi(100) * &u) * &p10(scale);
    fmt_dec_checked(&round_div(&num, &den, mode)?, scale)
}

/// 原価 → 売価。kind 0 利益率: 売価 = 原価 ÷ (1 − 率)（率 100 以上は !INVALID）。
/// kind 1 値入率: 売価 = 原価 × (1 + 率)（率 −100 以下は !INVALID）。cost は 0 以上・10^15 未満、結果も 10^15 未満
pub fn price_from_cost(cost: i64, kind: i64, percent: &str, rounding: i64) -> Res<i64> {
    price_from_cost_body(cost, kind, percent, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_PRICE_PRICE_FROM_COST, &[&cost, &kind, &percent, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn price_from_cost_body(cost: i64, kind: i64, percent: &str, rounding: i64) -> Res<i64> {
    check_enum(kind, 2)?;
    let mode = check_enum(rounding, 4)?;
    check_long_arg(cost)?;
    let (p, s) = parse_dec(percent, 18, 9)?;
    let one = &bi(100) * &p10(s);
    if cost < 0 {
        return Err(invalid("原価が負です").with_code(ec::NEGATIVE_VALUE));
    }
    if kind == 0 && p >= one {
        return Err(invalid("利益率が 100 以上です").with_code(ec::MARGIN_INVALID));
    }
    if kind == 1 && (&one + &p).sign() <= 0 {
        return Err(invalid("値入率が −100 以下です").with_code(ec::MARKUP_INVALID));
    }
    amount_ok(&bi(cost))?;
    let v = if kind == 0 {
        round_div(&(&bi(cost) * &one), &(&one - &p), mode)?
    } else {
        round_div(&(&bi(cost) * &(&one + &p)), &one, mode)?
    };
    amount_ok(&v)
}
