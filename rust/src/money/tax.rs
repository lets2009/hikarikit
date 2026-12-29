//! 消費税と端数処理。すべて整数（円）で計算し、浮動小数点は使わない。
//!
//! 金額の絶対値は 1,000 兆円未満（10^15 未満）、税率は 0〜100（%）の整数。範囲外は [`MoneyError`]。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::money::error_codes as ec;
use super::error::MoneyError;
use super::rounding::Rounding;
use std::collections::BTreeMap;

/// 扱う金額の絶対値の上限（この値未満）
pub const LIMIT: i64 = 1_000_000_000_000_000;

/// numerator / denominator を端数処理して整数にする（denominator は正）
pub fn round(numerator: i64, denominator: i64, mode: Rounding) -> Result<i64, MoneyError> {
    round_body(numerator, denominator, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_ROUND, &[&numerator, &denominator, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn round_body(numerator: i64, denominator: i64, mode: Rounding) -> Result<i64, MoneyError> {
    if denominator <= 0 {
        return Err(MoneyError::new("割る数は正にしてください").with_code(ec::DENOMINATOR_NOT_POSITIVE));
    }
    if numerator == i64::MIN {
        return Err(MoneyError::new("範囲外です").with_code(com::INT64_MIN));
    }
    Ok(round_i128(i128::from(numerator), i128::from(denominator), mode) as i64)
}

/// 128 ビットでの端数処理（分母は正。結果は分子の絶対値以下なので 64 ビットに収まる）
fn round_i128(numerator: i128, denominator: i128, mode: Rounding) -> i128 {
    let a = numerator.abs();
    let q = a / denominator;
    let r = a % denominator;
    let up = match mode {
        Rounding::Down => false,
        Rounding::Up => r > 0,
        Rounding::HalfUp => r >= denominator - r,
        Rounding::HalfEven => r > denominator - r || (r == denominator - r && q % 2 == 1),
    };
    let v = if up { q + 1 } else { q };
    if numerator < 0 {
        -v
    } else {
        v
    }
}

/// 税抜金額の消費税（外税）。税込は net ＋ 戻り値
pub fn tax_of_net(net: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    tax_of_net_body(net, rate, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_TAX_OF_NET, &[&net, &rate, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn tax_of_net_body(net: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    check_amount(net)?;
    check_rate(rate)?;
    Ok(round_i128(i128::from(net) * i128::from(rate), 100, mode) as i64)
}

/// 税抜 → 税込
pub fn gross_of_net(net: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    gross_of_net_body(net, rate, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_GROSS_OF_NET, &[&net, &rate, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn gross_of_net_body(net: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    Ok(net + tax_of_net(net, rate, mode)?)
}

/// 税込金額に含まれる消費税（内税）＝ gross × rate ÷ (100 + rate)。税抜は gross − 戻り値
pub fn tax_in_gross(gross: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    tax_in_gross_body(gross, rate, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_TAX_IN_GROSS, &[&gross, &rate, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn tax_in_gross_body(gross: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    check_amount(gross)?;
    check_rate(rate)?;
    Ok(round_i128(
        i128::from(gross) * i128::from(rate),
        i128::from(100 + rate),
        mode,
    ) as i64)
}

/// 税込 → 税抜
pub fn net_of_gross(gross: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    net_of_gross_body(gross, rate, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_NET_OF_GROSS, &[&gross, &rate, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn net_of_gross_body(gross: i64, rate: i32, mode: Rounding) -> Result<i64, MoneyError> {
    Ok(gross - tax_in_gross(gross, rate, mode)?)
}

/// インボイスの明細 1 行（税率と金額）
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Line {
    /// 税率（%）
    pub rate: i32,
    /// 金額
    pub amount: i64,
}

impl Line {
    /// 明細 1 行を作る
    pub fn new(rate: i32, amount: i64) -> Line {
        Line { rate, amount }
    }
}

/// 税率ごとの合計
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RateTotal {
    /// 税率（%）
    pub rate: i32,
    /// 税抜の合計
    pub net: i64,
    /// 消費税
    pub tax: i64,
    /// 税込の合計
    pub gross: i64,
}

/// インボイス（適格請求書）の消費税。明細の金額を税率ごとに合計してから、税率ごとに 1 回だけ端数処理する。
///
/// `inclusive` が true なら明細の金額は税込、false なら税抜。
/// 戻り値は税率の大きい順の合計（10% → 8% → …）。
pub fn invoice(lines: &[Line], inclusive: bool, mode: Rounding) -> Result<Vec<RateTotal>, MoneyError> {
    invoice_body(lines, inclusive, mode)
        .map_err(|e| e.look(crate::money::error_codes::LOOK_TAX_INVOICE, &[&lines, &inclusive, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn invoice_body(lines: &[Line], inclusive: bool, mode: Rounding) -> Result<Vec<RateTotal>, MoneyError> {
    let mut totals: BTreeMap<i32, i128> = BTreeMap::new();
    for l in lines {
        check_amount(l.amount)?;
        check_rate(l.rate)?;
        *totals.entry(l.rate).or_insert(0) += i128::from(l.amount);
    }
    let mut out = Vec::new();
    for (&rate, &sum) in totals.iter().rev() {
        let t = i64::try_from(sum).map_err(|_| MoneyError::new("合計が範囲外です"))?;
        if inclusive {
            let tax = tax_in_gross(t, rate, mode)?;
            out.push(RateTotal { rate, net: t - tax, tax, gross: t });
        } else {
            let tax = tax_of_net(t, rate, mode)?;
            out.push(RateTotal { rate, net: t, tax, gross: t + tax });
        }
    }
    Ok(out)
}

fn check_amount(a: i64) -> Result<(), MoneyError> {
    if a <= -LIMIT || a >= LIMIT {
        return Err(MoneyError::new("金額が範囲外です（絶対値 1,000 兆円未満）").with_code(ec::AMOUNT_OUT_OF_RANGE));
    }
    Ok(())
}

fn check_rate(rate: i32) -> Result<(), MoneyError> {
    if !(0..=100).contains(&rate) {
        return Err(MoneyError::new("税率が範囲外です（0〜100）").with_code(ec::RATE_OUT_OF_RANGE));
    }
    Ok(())
}
