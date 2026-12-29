//! 平均単価（`allocate.average.*`）。

use crate::com_error_detail::Look;
use crate::allocate::error_codes as ec;
use super::*;

/// 在庫の数量は小数点以下 3 桁まで
const QTY_SCALE: usize = 3;

fn qty_of(cell: &str) -> Res<Big> {
    let (q, s) = parse_dec(cell, 18, 9)?;
    if s > QTY_SCALE {
        return Err(invalid("数量は小数点以下 3 桁までです").with_code(ec::QTY_TOO_MANY_DECIMALS));
    }
    let q = &q * &p10(QTY_SCALE - s);
    if q.sign() < 0 {
        return Err(invalid("数量が負です").with_code(ec::NEGATIVE_VALUE));
    }
    Ok(q)
}

fn amt_of(cell: &str) -> Res<Big> {
    let (a, s) = parse_dec(cell, 18, 9)?;
    if s != 0 || a.sign() < 0 {
        return Err(invalid("金額は 0 以上の整数です").with_code(ec::AMOUNT_NOT_NONNEG_INTEGER));
    }
    Ok(a)
}

struct StockRow {
    is_in: bool,
    q: Big,
    a: Big,
}

/// 表の行 → [(種類, 数量×1000, 金額)]。形の誤りは !INVALID
fn rows_of(rows: &[Vec<String>], only_in: bool) -> Res<Vec<StockRow>> {
    if rows.is_empty() {
        return Err(invalid("表が空です").with_code(ec::TABLE_EMPTY));
    }
    let mut out = Vec::with_capacity(rows.len());
    for r in rows {
        if r.len() == 3 && r[0] == "I" {
            let (q, a) = (qty_of(&r[1])?, amt_of(&r[2])?);
            if q.sign() <= 0 {
                return Err(invalid("数量が 0 以下です").with_code(ec::QTY_NOT_POSITIVE));
            }
            out.push(StockRow { is_in: true, q, a });
        } else if r.len() == 2 && r[0] == "O" && !only_in {
            let q = qty_of(&r[1])?;
            if q.sign() <= 0 {
                return Err(invalid("数量が 0 以下です").with_code(ec::QTY_NOT_POSITIVE));
            }
            out.push(StockRow { is_in: false, q, a: bi(0) });
        } else {
            return Err(invalid("受払の行の形が不正です").with_code(ec::BAD_LEDGER_ROW));
        }
    }
    Ok(out)
}

/// 平均単価（q は 1 以上。呼び出し側で数量 0 以下の行を弾いている）
fn unit_price(a: &Big, q: &Big, ps: usize, mode: i32) -> Res<Big> {
    round_div(&(a * &p10(ps + QTY_SCALE)), q, mode)
}

fn pay_out(q_out: &Big, q_all: &Big, a_all: &Big, price: &Big, ps: usize, mode: i32) -> Res<Big> {
    if q_out == q_all {
        return Ok(a_all.clone());
    }
    let v = round_div(&(q_out * price), &p10(ps + QTY_SCALE), mode)?;
    if *a_all < v {
        return Ok(a_all.clone());
    }
    Ok(v)
}

/// Σ(単価×数量) ÷ Σ数量。単価・数量は小数の文字列の一覧（全体 12 桁・小数点以下 6 桁まで）で同じ件数・0 以上。
/// 件数 0・不一致・scale が 0〜6 の外・数量の合計 0 は !INVALID。結果は小数点以下 scale 桁の文字列（10^18 以上は !RANGE）
pub fn weighted(prices: &[String], quantities: &[String], scale: i64, rounding: i64) -> Res<String> {
    weighted_body(prices, quantities, scale, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_AVERAGE_WEIGHTED, &[&prices, &quantities, &scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn weighted_body(prices: &[String], quantities: &[String], scale: i64, rounding: i64) -> Res<String> {
    let mode = check_enum(rounding, 4)?;
    let pr = parse_dec_list(prices, 12, 6)?;
    let qs = parse_dec_list(quantities, 12, 6)?;
    if pr.is_empty() || pr.len() != qs.len() || !(0..=6).contains(&scale) {
        return Err(invalid("件数・桁数が不正です").with_code(ec::WEIGHTED_ARGS_INVALID));
    }
    if pr.iter().any(|x| x.0.sign() < 0) || qs.iter().any(|x| x.0.sign() < 0) {
        return Err(invalid("負の単価・数量です").with_code(ec::NEGATIVE_VALUE));
    }
    let sp = pr.iter().map(|x| x.1).max().unwrap_or(0);
    let sq = qs.iter().map(|x| x.1).max().unwrap_or(0);
    let (mut sum_q, mut num) = (Big::zero(), Big::zero());
    for i in 0..pr.len() {
        let p = &pr[i].0 * &p10(sp - pr[i].1);
        let q = &qs[i].0 * &p10(sq - qs[i].1);
        sum_q = &sum_q + &q;
        num = &num + &(&p * &q);
    }
    if sum_q.is_zero() {
        return Err(invalid("数量の合計が 0 です").with_code(ec::QTY_TOTAL_ZERO));
    }
    let scale = scale as usize;
    fmt_dec_checked(&round_div(&(&num * &p10(scale)), &(&sum_q * &p10(sp)), mode)?, scale)
}

/// 移動平均法の在庫の推移。rows は ["I", 数量, 受入金額]（受入）と ["O", 数量]（払出）の表。
/// 結果の各行は [在庫数量, 在庫金額, 平均単価, 払出金額]（文字列）。在庫数量・在庫金額が 10^15 以上は !RANGE
pub fn moving(rows: &[Vec<String>], price_scale: i64, rounding: i64) -> Res<Vec<Vec<String>>> {
    moving_body(rows, price_scale, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_AVERAGE_MOVING, &[&rows, &price_scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn moving_body(rows: &[Vec<String>], price_scale: i64, rounding: i64) -> Res<Vec<Vec<String>>> {
    let mode = check_enum(rounding, 4)?;
    need_items(rows.len())?;
    if !(0..=6).contains(&price_scale) {
        return Err(invalid("平均単価の桁数が不正です").with_code(ec::PRICE_SCALE_OUT_OF_RANGE));
    }
    let ps = price_scale as usize;
    let rs = rows_of(rows, false)?;
    let (mut q_all, mut a_all, mut price) = (bi(0), bi(0), bi(0));
    let mut out = Vec::new();
    for x in &rs {
        let mut pay = bi(0);
        if x.is_in {
            q_all = &q_all + &x.q;
            a_all = &a_all + &x.a;
            price = unit_price(&a_all, &q_all, ps, mode)?;
        } else {
            if x.q > q_all {
                return Err(invalid("在庫より多い払出です").with_code(ec::ISSUE_MORE_THAN_STOCK));
            }
            pay = pay_out(&x.q, &q_all, &a_all, &price, ps, mode)?;
            q_all = &q_all - &x.q;
            a_all = &a_all - &pay;
            if q_all.is_zero() {
                price = bi(0);
            }
        }
        if q_all >= bi(AMOUNT_LIMIT) || a_all >= bi(AMOUNT_LIMIT) || price >= bi(FIXED_LIMIT) {
            return Err(range_msg("在庫が範囲の外です").with_code(ec::STOCK_OUT_OF_RANGE));
        }
        out.push(vec![
            format_decimal_big(&q_all, QTY_SCALE, false),
            a_all.to_string(),
            format_decimal_big(&price, ps, false),
            pay.to_string(),
        ]);
    }
    Ok(out)
}

/// 総平均法。rows は ["I", 数量, 金額] の表（期首の繰越も I）。結果は [平均単価, 払出金額, 期末数量, 期末金額]（文字列）
pub fn total(rows: &[Vec<String>], issue_qty: &str, price_scale: i64, rounding: i64) -> Res<Vec<String>> {
    total_body(rows, issue_qty, price_scale, rounding)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_AVERAGE_TOTAL, &[&rows, &issue_qty, &price_scale, &rounding]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn total_body(rows: &[Vec<String>], issue_qty: &str, price_scale: i64, rounding: i64) -> Res<Vec<String>> {
    let mode = check_enum(rounding, 4)?;
    need_items(rows.len())?;
    let (iq, isc) = parse_dec(issue_qty, 18, 9)?;
    if !(0..=6).contains(&price_scale) {
        return Err(invalid("平均単価の桁数が不正です").with_code(ec::PRICE_SCALE_OUT_OF_RANGE));
    }
    let ps = price_scale as usize;
    let rs = rows_of(rows, true)?;
    if isc > QTY_SCALE || iq.sign() < 0 {
        return Err(invalid("払出数量が不正です").with_code(ec::ISSUE_QTY_INVALID));
    }
    let iq = &iq * &p10(QTY_SCALE - isc);
    let (mut q_all, mut a_all) = (Big::zero(), Big::zero());
    for x in &rs {
        q_all = &q_all + &x.q;
        a_all = &a_all + &x.a;
    }
    if iq > q_all {
        return Err(invalid("払出数量が在庫より多いです").with_code(ec::ISSUE_MORE_THAN_STOCK));
    }
    if q_all >= bi(AMOUNT_LIMIT) || a_all >= bi(AMOUNT_LIMIT) {
        return Err(range_msg("在庫が範囲の外です").with_code(ec::STOCK_OUT_OF_RANGE));
    }
    let price = unit_price(&a_all, &q_all, ps, mode)?;
    let mut pay = bi(0);
    if iq.sign() > 0 {
        pay = pay_out(&iq, &q_all, &a_all, &price, ps, mode)?;
    }
    Ok(vec![
        fmt_dec_checked(&price, ps)?,
        pay.to_string(),
        format_decimal_big(&(&q_all - &iq), QTY_SCALE, false),
        (&a_all - &pay).to_string(),
    ])
}
