//! aggregate.histogram: 度数分布。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::aggregate::error_codes as ec;
use crate::bizcore::scaled::{ck128, fmt_dec, parse_dec, parse_dlist, realign, rescale, s_dec, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, range_msg, spec_int, IntOpt, Res};
use std::collections::HashMap;

const HIST_MAX: i128 = 10000;
const HIST_KNOWN: [&str; 3] = ["width", "start", "right"];

/// 値 x が入る階級の番号（w > 0。right=1 は右閉じ）
fn class_index(x: i64, w: i64, st: i64, right: i64) -> i128 {
    let q = (x - st) as i128;
    let w = w as i128;
    if right == 0 {
        q.div_euclid(w)
    } else {
        -((-q).div_euclid(w)) - 1
    }
}

/// aggregate.histogram.bins: 階級ごとの [下限, 上限, 件数]（間の階級は 0 で補う）
pub fn bins(values: &[String], spec: &str) -> Res<Vec<Vec<String>>> {
    bins_body(values, spec).map_err(|e| e.look(crate::aggregate::error_codes::LOOK_HISTOGRAM_BINS, &[&values, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn bins_body(values: &[String], spec: &str) -> Res<Vec<Vec<String>>> {
    let (xs, s) = parse_dlist(values, N_MAX)?;
    let sp = parse_spec(spec, &HIST_KNOWN, &["width"])?;
    let (wm, ws) = s_dec(&sp, "width")?;
    let (sm, ss) = if sp.has("start") { s_dec(&sp, "start")? } else { (0, 0) };
    let right = spec_int(&sp, "right", IntOpt::new(0, 1, Some(0)))?;
    if wm <= 0 {
        return Err(invalid_w("width", "階級の幅は正です").with_code(ec::BAD_CLASS_WIDTH));
    }
    if xs.is_empty() {
        return Ok(Vec::new());
    }
    let sh = s.max(ws).max(ss);
    let xs2 = realign(&xs, s, sh)?;
    let w = rescale(wm, ws, sh)?;
    let st = rescale(sm, ss, sh)?;
    let ks: Vec<i128> = xs2.iter().map(|&x| class_index(x, w, st, right)).collect();
    let k0 = ks.iter().copied().min().unwrap_or(0);
    let k1 = ks.iter().copied().max().unwrap_or(0);
    if k1 - k0 + 1 > HIST_MAX {
        return Err(range_msg("階級が多すぎます").with_code(ec::TOO_MANY_CLASSES));
    }
    let mut cnt: HashMap<i128, i64> = HashMap::new();
    for k in &ks {
        *cnt.entry(*k).or_insert(0) += 1;
    }
    let mut out = Vec::new();
    let mut k = k0;
    while k <= k1 {
        let lo = st as i128 + k * w as i128;
        let hi = lo + w as i128;
        out.push(vec![fmt_dec(ck128(lo)?, sh), fmt_dec(ck128(hi)?, sh), cnt.get(&k).copied().unwrap_or(0).to_string()]);
        k += 1;
    }
    Ok(out)
}

/// aggregate.histogram.class_of: 値の入る階級の [下限, 上限]
pub fn class_of(value: &str, width: &str, start: &str, right: i64) -> Res<Vec<String>> {
    class_of_body(value, width, start, right)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_HISTOGRAM_CLASS_OF, &[&value, &width, &start, &right]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn class_of_body(value: &str, width: &str, start: &str, right: i64) -> Res<Vec<String>> {
    let (vm, vs) = parse_dec(value)?;
    let (wm, ws) = parse_dec(width)?;
    let (sm, ss) = parse_dec(start)?;
    if !(0..=1).contains(&right) {
        return Err(invalid("right は 0 か 1 です").with_code(com::BAD_ENUM));
    }
    if wm <= 0 {
        return Err(invalid("階級の幅は正です").with_code(ec::BAD_CLASS_WIDTH));
    }
    let sh = vs.max(ws).max(ss);
    let x = rescale(vm, vs, sh)?;
    let w = rescale(wm, ws, sh)?;
    let st = rescale(sm, ss, sh)?;
    let k = class_index(x, w, st, right);
    let lo = st as i128 + k * w as i128;
    Ok(vec![fmt_dec(ck128(lo)?, sh), fmt_dec(ck128(lo + w as i128)?, sh)])
}
