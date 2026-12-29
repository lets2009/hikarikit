//! ranking.abc: ABC 分析。

use crate::com_error_detail::Look;
use crate::ranking::error_codes as ec;
use super::col_dec;
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, p_digits, p_mode, parse_dec, parse_dlist, s_dec, scaled_div, DIG_FRAC, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, spec_int, Big, IntOpt, Res, Spec};

const ABC_KNOWN: [&str; 5] = ["a", "b", "edge", "digits", "mode"];

/// spec の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数。誤りは !INVALID@名前
fn pct2(sp: &Spec, name: &str) -> Res<i64> {
    let (mm, sc) = s_dec(sp, name)?;
    if sc > 2 {
        return Err(invalid_w(name, "小数点以下は 2 桁までです").with_code(ec::PERCENT_TOO_MANY_DECIMALS));
    }
    Ok(mm * 10i64.pow((2 - sc) as u32))
}

/// 引数の百分率（小数点以下 2 桁まで）→ 1/100 % 単位の整数
fn pct2_arg(s: &str) -> Res<i64> {
    let (mm, sc) = parse_dec(s)?;
    if sc > 2 {
        return Err(invalid("小数点以下は 2 桁までです").with_code(ec::PERCENT_TOO_MANY_DECIMALS));
    }
    Ok(mm * 10i64.pow((2 - sc) as u32))
}

/// ABC 分析（表は 名前|金額。spec は a・b・edge・digits・mode）。結果は 順位|名前|金額|構成比|累積構成比|区分 の行を金額の大きい順に
pub fn classify(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    classify_body(table, spec).map_err(|e| e.look(crate::ranking::error_codes::LOOK_ABC_CLASSIFY, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn classify_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let sp = parse_spec(spec, &ABC_KNOWN, &["a", "b"])?;
    let a100 = pct2(&sp, "a")?;
    let b100 = pct2(&sp, "b")?;
    if !(0 < a100 && a100 < b100 && b100 <= 10000) {
        return Err(invalid_w("b", "境目は 0 < a < b <= 100 です").with_code(ec::BAD_ABC_BOUNDARY));
    }
    let edge = spec_int(&sp, "edge", IntOpt::new(0, 1, Some(0)))?;
    let d = spec_int(&sp, "digits", IntOpt::new(0, DIG_FRAC as i64, Some(2)))? as usize;
    let m = spec_int(&sp, "mode", IntOpt::new(0, 3, Some(1)))? as i32;
    let (xs, s) = col_dec(table, 1)?;
    if xs.iter().any(|&x| x < 0) {
        return Err(invalid("金額が負です").with_code(ec::NEGATIVE_AMOUNT));
    }
    if table.is_empty() {
        return Ok(Vec::new());
    }
    let total: i128 = xs.iter().map(|&x| x as i128).sum();
    if total == 0 {
        return Err(invalid("合計が 0 です").with_code(ec::TOTAL_ZERO));
    }
    let mut idx: Vec<usize> = (0..xs.len()).collect();
    idx.sort_by(|&a, &b| xs[b].cmp(&xs[a]).then(a.cmp(&b)));
    let bt = Big::from_i128(total);
    let mut out = Vec::with_capacity(idx.len());
    let mut cum: i128 = 0;
    for (k, &i) in idx.iter().enumerate() {
        let before = cum;
        cum += xs[i] as i128;
        let r = if edge == 0 { cum } else { before };
        let lhs = r * 10000;
        let (ta, tb) = (a100 as i128 * total, b100 as i128 * total);
        let cls = if edge == 0 {
            if lhs <= ta {
                "A"
            } else if lhs <= tb {
                "B"
            } else {
                "C"
            }
        } else if lhs < ta {
            "A"
        } else if lhs < tb {
            "B"
        } else {
            "C"
        };
        let share = scaled_div(&Big::from_i128(xs[i] as i128 * 100), &bt, 0, d as i64, m)?;
        let cs = scaled_div(&Big::from_i128(cum * 100), &bt, 0, d as i64, m)?;
        out.push(vec![(k + 1).to_string(), table[i][0].clone(), fmt_dec(xs[i], s), fmt_dec(share, d), fmt_dec(cs, d), cls.to_string()]);
    }
    Ok(out)
}

/// classify の結果の区分ごとの集計（件数・金額・構成比）。合計が 0 なら None
pub fn summary(result: &[Vec<String>], digits: i64, mode: i64) -> Res<Option<Vec<Vec<String>>>> {
    summary_body(result, digits, mode)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_ABC_SUMMARY, &[&result, &digits, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn summary_body(result: &[Vec<String>], digits: i64, mode: i64) -> Res<Option<Vec<Vec<String>>>> {
    need_rows(result.len(), N_MAX)?;
    let d = p_digits(digits)?;
    let m = p_mode(mode)?;
    let (xs, s) = col_dec(result, 2)?;
    for r in result {
        if r.len() < 6 || !matches!(r[5].as_str(), "A" | "B" | "C") {
            return Err(invalid("classify の結果の形ではありません").with_code(ec::BAD_CLASSIFY_RESULT));
        }
    }
    let mut cnt = [0usize; 3];
    let mut amt = [0i128; 3];
    let mut total: i128 = 0;
    for (r, &x) in result.iter().zip(xs.iter()) {
        let c = match r[5].as_str() {
            "A" => 0,
            "B" => 1,
            _ => 2,
        };
        cnt[c] += 1;
        amt[c] += x as i128;
        total += x as i128;
    }
    if total == 0 {
        return Ok(None);
    }
    let bt = Big::from_i128(total);
    let mut out = Vec::with_capacity(3);
    for (c, name) in ["A", "B", "C"].iter().enumerate() {
        let share = scaled_div(&Big::from_i128(amt[c] * 100), &bt, 0, d as i64, m)?;
        out.push(vec![name.to_string(), cnt[c].to_string(), fmt_dec(ck128(amt[c])?, s), fmt_dec(share, d)]);
    }
    Ok(Some(out))
}

/// 累積構成比が pct（%）に達するまでの件数。合計が 0 なら None
pub fn pareto_count(values: &[String], pct: &str) -> Res<Option<i64>> {
    pareto_count_body(values, pct)
        .map_err(|e| e.look(crate::ranking::error_codes::LOOK_ABC_PARETO_COUNT, &[&values, &pct]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn pareto_count_body(values: &[String], pct: &str) -> Res<Option<i64>> {
    let (xs, _) = parse_dlist(values, N_MAX)?;
    let p = pct2_arg(pct)?;
    if !(0 < p && p <= 10000) {
        return Err(invalid("累積構成比は 0 より大きく 100 以下です").with_code(ec::BAD_PARETO_PERCENT));
    }
    if xs.iter().any(|&x| x < 0) {
        return Err(invalid("金額が負です").with_code(ec::NEGATIVE_AMOUNT));
    }
    let total: i128 = xs.iter().map(|&x| x as i128).sum();
    if total == 0 {
        return Ok(None);
    }
    let mut ys = xs.clone();
    ys.sort_unstable_by(|a, b| b.cmp(a));
    let mut cum: i128 = 0;
    // 最後まで足せば cum = total で必ず届く（p は 10000 以下）。届かない場合は無い
    let k = ys.iter().position(|&x| {
        cum += x as i128;
        cum * 10000 >= p as i128 * total
    });
    Ok(Some(k.map_or(xs.len(), |k| k + 1) as i64))
}
