//! aggregate.age: 年齢階級。

use crate::com_error_detail::Look;
use crate::aggregate::error_codes as ec;
use super::util::pdate;
use crate::bizcore::scaled::{need_list, N_MAX};
use crate::bizcore::{invalid, range_msg, Res};
use crate::dates_calc::base::from_ord;
use std::collections::HashMap;

const AGE_MAX: i64 = 200;

/// 基準日 on の満年齢（birth, on は通日）
fn age_of(birth: i64, on: i64) -> i64 {
    let (by, bm, bd) = from_ord(birth);
    let (oy, om, od) = from_ord(on);
    let mut a = oy - by;
    if om * 100 + od < bm * 100 + bd {
        a -= 1;
    }
    a
}

/// 階級の幅・まとめる年齢の確かめ
fn need_band(width: i64, open_from: i64) -> Res<()> {
    if !(1..=100).contains(&width) {
        return Err(invalid("幅は 1〜100 です").with_code(ec::BAD_BAND_WIDTH));
    }
    if !(0..=AGE_MAX).contains(&open_from) {
        return Err(invalid("まとめる年齢は 0〜200 です").with_code(ec::BAD_OPEN_FROM));
    }
    if open_from > 0 && open_from % width != 0 {
        return Err(invalid("まとめる年齢は幅の倍数です").with_code(ec::BAD_OPEN_FROM));
    }
    Ok(())
}

/// aggregate.age.age_band: 年齢の階級名（`0-4`・`65+` など）
pub fn age_band(age: i64, width: i64, open_from: i64) -> Res<String> {
    age_band_body(age, width, open_from)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_AGE_AGE_BAND, &[&age, &width, &open_from]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn age_band_body(age: i64, width: i64, open_from: i64) -> Res<String> {
    if age < 0 {
        return Err(invalid("年齢が負です").with_code(ec::AGE_NEGATIVE));
    }
    if age > AGE_MAX {
        return Err(range_msg("年齢は 200 までです").with_code(ec::AGE_TOO_LARGE));
    }
    need_band(width, open_from)?;
    if open_from > 0 && age >= open_from {
        return Ok(format!("{}+", open_from));
    }
    let lo = age / width * width;
    Ok(format!("{}-{}", lo, lo + width - 1))
}

/// aggregate.age.by_age_band: 生年月日の一覧の年齢階級ごとの人数（間の階級は 0 で補う）
pub fn by_age_band(births: &[String], asof: &str, width: i64, open_from: i64) -> Res<Vec<Vec<String>>> {
    by_age_band_body(births, asof, width, open_from)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_AGE_BY_AGE_BAND, &[&births, &asof, &width, &open_from]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn by_age_band_body(births: &[String], asof: &str, width: i64, open_from: i64) -> Res<Vec<Vec<String>>> {
    need_list(births.len(), N_MAX)?;
    let on = pdate(asof)?;
    need_band(width, open_from)?;
    let mut ds = Vec::with_capacity(births.len());
    for b in births {
        ds.push(pdate(b)?);
    }
    if ds.iter().any(|&d| d > on) {
        return Err(invalid("基準日より後の生年月日があります").with_code(ec::BIRTH_AFTER_BASE_DATE));
    }
    if ds.is_empty() {
        return Ok(Vec::new());
    }
    let ages: Vec<i64> = ds.iter().map(|&d| age_of(d, on)).collect();
    if ages.iter().copied().max().unwrap_or(0) > AGE_MAX {
        return Err(range_msg("年齢は 200 までです").with_code(ec::AGE_TOO_LARGE));
    }
    let key: Vec<i64> = ages.iter().map(|&a| if open_from > 0 && a >= open_from { open_from } else { a / width * width }).collect();
    let lo = key.iter().copied().min().unwrap_or(0);
    let hi = key.iter().copied().max().unwrap_or(0);
    let mut cnt: HashMap<i64, i64> = HashMap::new();
    for k in &key {
        *cnt.entry(*k).or_insert(0) += 1;
    }
    let mut out = Vec::new();
    let mut k = lo;
    while k <= hi {
        let lab = if open_from > 0 && k >= open_from { format!("{}+", open_from) } else { format!("{}-{}", k, k + width - 1) };
        out.push(vec![lab, cnt.get(&k).copied().unwrap_or(0).to_string()]);
        k += width;
    }
    Ok(out)
}
