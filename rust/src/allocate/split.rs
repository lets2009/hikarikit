//! 比で配る・等分・値引きの配分・税の按分（`allocate.split.*`）。

use crate::com_error_detail::Look;
use crate::allocate::error_codes as ec;
use super::*;
use crate::bizcore::muldiv;
use crate::money::{tax, Rounding};
use std::cmp::Ordering;

const REMAINDER_MODES: i64 = 4; // 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整

/// total（0 以上）を重み w（0 以上・合計は正）で配る
fn split_abs(total: i64, w: &[i64], mode: i32) -> Res<Vec<i64>> {
    let s: i64 = w.iter().sum();
    let n = w.len();
    let pos: Vec<usize> = (0..n).filter(|&i| w[i] > 0).collect();
    let mut shares = vec![0i64; n];
    if mode == 3 {
        let mut sum = 0i64;
        for (i, &x) in w.iter().enumerate() {
            shares[i] = muldiv(total, x, s, 1)?;
            sum += shares[i];
        }
        let last = pos[pos.len() - 1];
        shares[last] += total - sum;
        if shares[last] < 0 {
            return Err(range_msg("調整した値が負になります").with_code(ec::ADJUSTED_NEGATIVE));
        }
        return Ok(shares);
    }
    let mut rems = vec![0i128; n];
    let mut sum = 0i64;
    for (i, &x) in w.iter().enumerate() {
        let t = total as i128 * x as i128;
        shares[i] = (t / s as i128) as i64;
        rems[i] = t % s as i128;
        sum += shares[i];
    }
    let rem = total - sum;
    match mode {
        0 => {
            let mut order = pos;
            order.sort_by(|&a, &b| match rems[b].cmp(&rems[a]) {
                Ordering::Equal => a.cmp(&b),
                o => o,
            });
            let mut k = 0i64;
            // 端数 rem は、正の重みの件数より必ず少ない（各行の小数部は 1 未満）ので、order の範囲は越えない
            while k < rem {
                shares[order[k as usize]] += 1;
                k += 1;
            }
        }
        1 => shares[pos[0]] += rem,
        _ => shares[pos[pos.len() - 1]] += rem,
    }
    Ok(shares)
}

fn by_ratio_inner(total: i64, weights: &[i64], mode: i32) -> Res<Vec<i64>> {
    let sum_w = sum_big(weights);
    if weights.is_empty() || weights.iter().any(|&x| x < 0) || sum_w.is_zero() {
        return Err(invalid("重みが不正です").with_code(ec::WEIGHTS_INVALID));
    }
    amount_ok(&bi(total))?;
    if sum_w >= bi(AMOUNT_LIMIT) {
        return Err(range_msg("重みの合計が範囲の外です").with_code(ec::SUM_OUT_OF_RANGE));
    }
    let mut sh = split_abs(total.abs(), weights, mode)?;
    if total < 0 {
        for x in sh.iter_mut() {
            *x = -*x;
        }
    }
    Ok(sh)
}

/// total を重み（0 以上の整数の一覧）の比で配る。合計は必ず total に合う。負の total は絶対値で配って符号を戻す。
/// remainder: 0 最大剰余法・1 先頭に寄せる・2 最後に寄せる・3 四捨五入して最後で調整。
/// 重みが空・負・合計 0 は !INVALID。|total| ≥ 10^15・重みの合計 ≥ 10^15・要素 1000 超は !RANGE（3 は調整が負になっても !RANGE）
pub fn by_ratio(total: i64, weights: &[i64], remainder: i64) -> Res<Vec<i64>> {
    by_ratio_body(total, weights, remainder)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_SPLIT_BY_RATIO, &[&total, &weights, &remainder]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn by_ratio_body(total: i64, weights: &[i64], remainder: i64) -> Res<Vec<i64>> {
    let mode = check_enum(remainder, REMAINDER_MODES)?;
    check_longs(&[total])?;
    check_longs(weights)?;
    need_items(weights.len())?;
    by_ratio_inner(total, weights, mode)
}

/// total を n 等分する。remainder: 0 先頭から 1 円ずつ・1 最後から 1 円ずつ・2 先頭にまとめる・3 最後にまとめる。
/// n < 1 は !INVALID、n > 1000・|total| ≥ 10^15 は !RANGE。負の total は符号を戻す
pub fn equal(total: i64, n: i64, remainder: i64) -> Res<Vec<i64>> {
    equal_body(total, n, remainder)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_SPLIT_EQUAL, &[&total, &n, &remainder]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn equal_body(total: i64, n: i64, remainder: i64) -> Res<Vec<i64>> {
    let mode = check_enum(remainder, 4)?;
    check_longs(&[total])?;
    if n < 1 {
        return Err(invalid("人数が 1 未満です").with_code(ec::PEOPLE_LESS_THAN_1));
    }
    amount_ok(&bi(total))?;
    if n > 1000 {
        return Err(range_msg("人数が多すぎます").with_code(ec::PEOPLE_TOO_MANY));
    }
    let a = total.abs();
    let (q, rm) = (a / n, (a % n) as usize);
    let n = n as usize;
    let mut out = vec![q; n];
    match mode {
        0 => (0..rm).for_each(|i| out[i] += 1),
        1 => (0..rm).for_each(|i| out[n - 1 - i] += 1),
        2 => out[0] += rm as i64,
        _ => out[n - 1] += rm as i64,
    }
    if total < 0 {
        for x in out.iter_mut() {
            *x = -*x;
        }
    }
    Ok(out)
}

/// 明細ごとの値引き額（行ごと）を返す。どの行も 0 以上・行の金額以下で、合計は discount に一致する。
/// amounts は 0 以上の整数の一覧（空は !INVALID）、0 ≤ discount ≤ 合計（外は !INVALID）。合計が 0 なら全部 0。
/// 範囲の上限（10^15 など）は見ない（呼び出し側の関数が決める。tsuhan が使う内部 API）
pub fn discount_shares(amounts: &[i64], discount: i64, remainder: i64) -> Res<Vec<i64>> {
    let mode = check_enum(remainder, REMAINDER_MODES)?;
    check_longs(amounts)?;
    check_longs(&[discount])?;
    if amounts.is_empty() || amounts.iter().any(|&x| x < 0) || discount < 0 || bi(discount) > sum_big(amounts) {
        return Err(invalid("明細・値引きが不正です").with_code(ec::LINES_DISCOUNT_INVALID));
    }
    discount_shares_inner(amounts, discount, mode)
}

/// 明細ごとの値引きの配分。値引きの合計を明細の金額の比で配り、値引き後の金額を返す。
/// 明細が空・負の金額・値引きが負・値引きが合計より大きいは !INVALID。値引き 0 はそのまま返す。
/// 値引き ≥ 10^15・明細の合計 ≥ 10^15・明細 1000 超は !RANGE
pub fn discount(amounts: &[i64], discount: i64, remainder: i64) -> Res<Vec<i64>> {
    discount_body(amounts, discount, remainder)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_SPLIT_DISCOUNT, &[&amounts, &discount, &remainder]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn discount_body(amounts: &[i64], discount: i64, remainder: i64) -> Res<Vec<i64>> {
    let mode = check_enum(remainder, REMAINDER_MODES)?;
    check_longs(amounts)?;
    check_longs(&[discount])?;
    need_items(amounts.len())?;
    let total = sum_big(amounts);
    if amounts.is_empty() || amounts.iter().any(|&x| x < 0) || discount < 0 || bi(discount) > total {
        return Err(invalid("明細・値引きが不正です").with_code(ec::LINES_DISCOUNT_INVALID));
    }
    if discount == 0 {
        return Ok(amounts.to_vec());
    }
    amount_ok(&bi(discount))?;
    if total >= bi(AMOUNT_LIMIT) {
        return Err(range_msg("明細の合計が範囲の外です").with_code(ec::SUM_OUT_OF_RANGE));
    }
    let sh = discount_shares_inner(amounts, discount, mode)?;
    Ok(amounts.iter().zip(sh).map(|(a, s)| a - s).collect())
}

/// 税抜の合計に 1 回だけ消費税を計算し（money の tax_of_net）、その税を明細の税抜金額の比で配る。
/// 行は [税抜, 消費税, 税込]（文字列）。税率 0〜100 以外・明細が空・負の金額は !INVALID、合計 ≥ 10^15 は !RANGE。合計 0 なら全行 0
pub fn tax_to_lines(nets: &[i64], rate: i64, rounding: i64, remainder: i64) -> Res<Vec<Vec<String>>> {
    tax_to_lines_body(nets, rate, rounding, remainder)
        .map_err(|e| e.look(crate::allocate::error_codes::LOOK_SPLIT_TAX_TO_LINES, &[&nets, &rate, &rounding, &remainder]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn tax_to_lines_body(nets: &[i64], rate: i64, rounding: i64, remainder: i64) -> Res<Vec<Vec<String>>> {
    check_enum(rounding, 4)?;
    let rem_mode = check_enum(remainder, REMAINDER_MODES)?;
    check_longs(nets)?;
    need_items(nets.len())?;
    if nets.is_empty() || nets.iter().any(|&x| x < 0) || !(0..=100).contains(&rate) {
        return Err(invalid("明細・税率が不正です").with_code(ec::LINES_TAX_INVALID));
    }
    let total = sum_big(nets);
    let total_i = amount_ok(&total)?;
    let mode = Rounding::of_code(rounding as i32).map_err(|e| invalid(e.message()))?;
    let tx = tax::tax_of_net(total_i, rate as i32, mode).map_err(|e| invalid(e.message()))?;
    let sh = if total.sign() > 0 {
        by_ratio_inner(tx, nets, rem_mode)?
    } else {
        vec![0; nets.len()]
    };
    Ok(nets
        .iter()
        .zip(sh)
        .map(|(n, s)| vec![n.to_string(), s.to_string(), (n + s).to_string()])
        .collect())
}

fn discount_shares_inner(amounts: &[i64], disc: i64, mode: i32) -> Res<Vec<i64>> {
    let n = amounts.len();
    let total = sum_big(amounts);
    let mut sh = vec![0i64; n];
    // 呼び出し側が 0 ≤ disc ≤ total を確かめているので、disc > 0 なら total > 0
    if disc == 0 {
        return Ok(sh);
    }
    let d = bi(disc);
    if mode == 3 {
        let mut sum = Big::zero();
        for (i, &a) in amounts.iter().enumerate() {
            let v = round_div(&(&d * &bi(a)), &total, 1)?;
            sh[i] = v.to_i64().unwrap_or(0);
            sum = &sum + &v;
        }
        let mut carry = &d - &sum;
        for i in (0..n).rev() {
            // 合計との差を最後の行から。入りきらない分は前の行へ順に回す
            let v = &bi(sh[i]) + &carry;
            let mut c = v.clone();
            if c.sign() < 0 {
                c = bi(0);
            }
            if c > bi(amounts[i]) {
                c = bi(amounts[i]);
            }
            sh[i] = c.to_i64().unwrap_or(0);
            carry = &v - &c;
        }
        return Ok(sh);
    }
    let mut rems: Vec<Big> = Vec::with_capacity(n);
    let mut sum = Big::zero();
    for (i, &a) in amounts.iter().enumerate() {
        let (q, r) = (&d * &bi(a)).quo_rem(&total);
        sh[i] = q.to_i64().unwrap_or(0);
        rems.push(r);
        sum = &sum + &q;
    }
    let rem = (&d - &sum).to_i64().unwrap_or(0);
    if mode == 0 {
        let mut order: Vec<usize> = (0..n).filter(|&i| amounts[i] > 0).collect();
        order.sort_by(|&a, &b| match rems[b].cmp(&rems[a]) {
            Ordering::Equal => a.cmp(&b),
            o => o,
        });
        let mut k = 0i64;
        // 端数 rem は、正の金額の行の件数より必ず少ない（各行の小数部は 1 未満）ので、order の範囲は越えない
        while k < rem {
            sh[order[k as usize]] += 1;
            k += 1;
        }
        return Ok(sh);
    }
    let mut rem = rem;
    for j in 0..n {
        let i = if mode == 1 { j } else { n - 1 - j };
        let take = (amounts[i] - sh[i]).min(rem);
        sh[i] += take;
        rem -= take;
    }
    Ok(sh)
}
