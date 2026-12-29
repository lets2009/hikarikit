//! ranking.rank: 順位づけ。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::ranking::error_codes as ec;
use super::col_dec;
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, p_digits, p_mode, parse_dec, parse_dlist, realign, rescale, scaled_div, sqrt_ratio_round, N_MAX};
use crate::bizcore::{invalid, pow10, range_msg, Big, Res};

fn need01(v: i64) -> Res<i64> {
    if !(0..=1).contains(&v) {
        return Err(invalid("0 か 1 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

fn need_ties(v: i64) -> Res<i64> {
    if !(0..=3).contains(&v) {
        return Err(invalid("同順位の付け方は 0〜3 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

/// 順位づけの並び（順位 1 が先頭）。同じ値は入力の順
fn order_idx(xs: &[i64], order: i64) -> Vec<usize> {
    let mut idx: Vec<usize> = (0..xs.len()).collect();
    if order == 0 {
        idx.sort_by(|&a, &b| xs[b].cmp(&xs[a]).then(a.cmp(&b)));
    } else {
        idx.sort_by(|&a, &b| xs[a].cmp(&xs[b]).then(a.cmp(&b)));
    }
    idx
}

/// 各要素の順位（文字列）を入力の順に返す。もう 1 つは順位の並び
fn ranks(xs: &[i64], order: i64, ties: i64) -> (Vec<String>, Vec<usize>) {
    let idx = order_idx(xs, order);
    let mut out = vec![String::new(); xs.len()];
    let mut pos = 0usize;
    let mut dense = 0usize;
    while pos < idx.len() {
        let mut q = pos;
        while q < idx.len() && xs[idx[q]] == xs[idx[pos]] {
            q += 1;
        }
        dense += 1;
        let k = q - pos;
        for t in pos..q {
            out[idx[t]] = match ties {
                0 => (pos + 1).to_string(),
                1 => dense.to_string(),
                2 => {
                    let v2 = 2 * (pos + 1) + k - 1;
                    format!("{}.{}", v2 / 2, if v2 % 2 == 1 { 5 } else { 0 })
                }
                _ => (t + 1).to_string(),
            };
        }
        pos = q;
    }
    (out, idx)
}

/// 順位づけ（order 0 は大きい順・1 は小さい順。ties 0 は先頭の順位・1 は詰める・2 は平均・3 は入力の順）
pub fn rank(values: &[String], order: i64, ties: i64) -> Res<Vec<String>> {
    rank_body(values, order, ties)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_RANK_RANK, &[&values, &order, &ties]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn rank_body(values: &[String], order: i64, ties: i64) -> Res<Vec<String>> {
    let (xs, _) = parse_dlist(values, N_MAX)?;
    let o = need01(order)?;
    let t = need_ties(ties)?;
    Ok(ranks(&xs, o, t).0)
}

/// 表（0 列目が名前・1 列目が値）の順位づけ。結果は 名前|値|順位 の行を順位の順に
pub fn rank_table(table: &[Vec<String>], order: i64, ties: i64) -> Res<Vec<Vec<String>>> {
    rank_table_body(table, order, ties)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_RANK_RANK_TABLE, &[&table, &order, &ties]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn rank_table_body(table: &[Vec<String>], order: i64, ties: i64) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let o = need01(order)?;
    let t = need_ties(ties)?;
    let (xs, _) = col_dec(table, 1)?;
    let (rk, idx) = ranks(&xs, o, t);
    Ok(idx.iter().map(|&i| vec![table[i][0].clone(), table[i][1].clone(), rk[i].clone()]).collect())
}

/// 上位 n 件（同順位を含めるなら with_ties）。結果は 順位|名前|値 の行
pub fn top_n(table: &[Vec<String>], n: i64, order: i64, with_ties: bool) -> Res<Vec<Vec<String>>> {
    top_n_body(table, n, order, with_ties)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_RANK_TOP_N, &[&table, &n, &order, &with_ties]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn top_n_body(table: &[Vec<String>], n: i64, order: i64, with_ties: bool) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    if n < 0 {
        return Err(invalid("件数が負です").with_code(ec::TOP_N_NEGATIVE));
    }
    if n > N_MAX as i64 {
        return Err(range_msg("件数が多すぎます").with_code(ec::TOP_N_TOO_LARGE));
    }
    let o = need01(order)?;
    let (xs, _) = col_dec(table, 1)?;
    let (rk, idx) = ranks(&xs, o, 0);
    if n == 0 || table.is_empty() {
        return Ok(Vec::new());
    }
    let mut cut = (n as usize).min(idx.len());
    if with_ties {
        while cut < idx.len() && xs[idx[cut]] == xs[idx[cut - 1]] {
            cut += 1;
        }
    }
    Ok(idx[..cut].iter().map(|&i| vec![rk[i].clone(), table[i][0].clone(), table[i][1].clone()]).collect())
}

/// 百分位順位。一覧が 2 件未満・値が一覧に無いときは None
pub fn percent_rank(values: &[String], value: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    percent_rank_body(values, value, digits, mode)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_RANK_PERCENT_RANK, &[&values, &value, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn percent_rank_body(values: &[String], value: &str, digits: i64, mode: i64) -> Res<Option<String>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let (vm, vs) = parse_dec(value)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let s2 = s.max(vs);
    let xs2 = realign(&xs, s, s2)?;
    let v2 = rescale(vm, vs, s2)?;
    let n = xs2.len();
    if n < 2 || !xs2.contains(&v2) {
        return Ok(None);
    }
    let less = xs2.iter().filter(|&&x| x < v2).count() as i64;
    let v = scaled_div(&Big::from_i64(less * 100), &Big::from_i64(n as i64 - 1), 0, d as i64, m)?;
    Ok(Some(fmt_dec(v, d)))
}

/// 偏差値（50 + 10 × (x − 平均) ÷ 標準偏差）
pub fn deviation_score(values: &[String], digits: i64, mode: i64) -> Res<Vec<String>> {
    deviation_score_body(values, digits, mode)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_RANK_DEVIATION_SCORE, &[&values, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn deviation_score_body(values: &[String], digits: i64, mode: i64) -> Res<Vec<String>> {
    let (xs, _) = parse_dlist(values, N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let n = xs.len();
    if n == 0 {
        return Ok(Vec::new());
    }
    // w = n·Σ(x−x0)² − (Σ(x−x0))²、tt = Σ(x−x0)
    let (mut tt, mut q) = (0i128, 0i128);
    for &x in &xs {
        let r = x as i128 - xs[0] as i128;
        tt += r;
        q += r * r;
    }
    let w = Big::from_i128(n as i128).mul(&Big::from_i128(q)).sub(&Big::from_i128(tt).mul(&Big::from_i128(tt)));
    let base = 50 * pow10(d)? as i128;
    let mut out = Vec::with_capacity(n);
    for &x in &xs {
        if w.is_zero() {
            out.push(fmt_dec(base as i64, d));
            continue;
        }
        let dev = n as i128 * (x as i128 - xs[0] as i128) - tt;
        let bd = Big::from_i128(dev);
        let v = sqrt_ratio_round(&bd.mul(&bd), &w, d as i64 + 1, m)? as i128;
        let ans = base + if dev < 0 { -v } else { v };
        out.push(fmt_dec(ck128(ans)?, d));
    }
    Ok(out)
}
