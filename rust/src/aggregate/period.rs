//! aggregate.period: 期間の名前と期間ごとの集計。

use crate::com_error_detail::Look;
use crate::bizcore::error_codes as bec;
use crate::dates_calc::error_codes as cec;
use crate::com_error_codes as com;
use crate::aggregate::error_codes as ec;
use super::util::Bz;
use crate::dates_terms::fiscal_month;
use super::util::{col_dec, pdate};
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, range_msg, spec_int, IntOpt, Res, Spec};
use crate::dates_calc::base::{date_of, fmt_date, from_ord, iso_wd, to_ord};
use std::collections::{BTreeMap, BTreeSet};

/// 期間の一覧・欠けた期間の補いで数える日数の上限
const SPAN_MAX: i64 = 36600;
const PERIOD_KNOWN: [&str; 4] = ["start", "closing", "naming", "fill"];

/// 指定を読む → (start, closing, naming, fill)。start は単位 3〜5、closing は単位 7 で必須
fn period_args(spec: &str, unit: i64) -> Res<(i64, i64, i64, i64)> {
    let sp: Spec = parse_spec(spec, &PERIOD_KNOWN, &[])?;
    if (3..=5).contains(&unit) && !sp.has("start") {
        return Err(invalid_w("start", "start が必要です").with_code(bec::SPEC_MISSING_NAME));
    }
    if unit == 7 && !sp.has("closing") {
        return Err(invalid_w("closing", "closing が必要です").with_code(bec::SPEC_MISSING_NAME));
    }
    let start = spec_int(&sp, "start", IntOpt::new(1, 12, Some(4)))?;
    let closing = spec_int(&sp, "closing", IntOpt::new(0, 31, Some(31)))?;
    let naming = spec_int(&sp, "naming", IntOpt::new(0, 1, Some(0)))?;
    if unit == 7 && naming == 1 && closing > 28 {
        return Err(invalid_w("naming", "naming=1 の締め日は 0〜28 です").with_code(ec::BAD_NAMING_CLOSING));
    }
    let fill = spec_int(&sp, "fill", IntOpt::new(0, 1, Some(0)))?;
    Ok((start, closing, naming, fill))
}

/// 単位の番号（0〜7）の確かめ
fn need_unit(unit: i64) -> Res<i64> {
    if !(0..=7).contains(&unit) {
        return Err(invalid("単位は 0〜7 です").with_code(com::BAD_ENUM));
    }
    Ok(unit)
}

/// 通日 n の期間の名前
pub(crate) fn period_label(n: i64, unit: i64, start: i64, closing: i64, naming: i64) -> Res<String> {
    let (y, m, _) = from_ord(n);
    let k = (m - start).rem_euclid(12);
    let fy = if m >= start { y } else { y - 1 };
    Ok(match unit {
        0 => fmt_date(n),
        1 => {
            let th = n - iso_wd(n) + 4;
            let (wy, _, _) = from_ord(th);
            let wk = (th - to_ord(wy, 1, 1)).div_euclid(7) + 1;
            format!("{:04}-W{:02}", wy, wk)
        }
        2 => format!("{:04}-{:02}", y, m),
        3 => format!("{:04}-Q{}", fy, k / 3 + 1),
        4 => format!("{:04}-H{}", fy, if k < 6 { 1 } else { 2 }),
        5 => format!("{:04}", fy),
        6 => format!("{:04}", y),
        _ => fiscal_month(date_of(n).bz()?, closing, naming)?,
    })
}

/// 期間 n1〜n2 に出てくる期間の名前の昇順
fn all_labels(n1: i64, n2: i64, unit: i64, start: i64, closing: i64, naming: i64) -> Res<Vec<String>> {
    if n2 - n1 > SPAN_MAX {
        return Err(range_msg("期間が長すぎます").with_code(ec::PERIOD_TOO_LONG));
    }
    let mut seen = BTreeSet::new();
    for n in n1..=n2 {
        seen.insert(period_label(n, unit, start, closing, naming)?);
    }
    Ok(seen.into_iter().collect())
}

/// aggregate.period.period_of: 日付の属する期間の名前
pub fn period_of(date: &str, unit: i64, spec: &str) -> Res<String> {
    period_of_body(date, unit, spec)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_PERIOD_PERIOD_OF, &[&date, &unit, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn period_of_body(date: &str, unit: i64, spec: &str) -> Res<String> {
    let d = pdate(date)?;
    let u = need_unit(unit)?;
    let (start, closing, naming, _) = period_args(spec, u)?;
    period_label(d, u, start, closing, naming)
}

/// aggregate.period.list_periods: 期間 from〜to に出てくる期間の名前の一覧（昇順）
pub fn list_periods(from_date: &str, to_date: &str, unit: i64, spec: &str) -> Res<Vec<String>> {
    list_periods_body(from_date, to_date, unit, spec)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_PERIOD_LIST_PERIODS, &[&from_date, &to_date, &unit, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn list_periods_body(from_date: &str, to_date: &str, unit: i64, spec: &str) -> Res<Vec<String>> {
    let a = pdate(from_date)?;
    let b = pdate(to_date)?;
    let u = need_unit(unit)?;
    let (start, closing, naming, _) = period_args(spec, u)?;
    if a > b {
        return Err(invalid("開始が終了より後です").with_code(cec::PERIOD_REVERSED));
    }
    all_labels(a, b, u, start, closing, naming)
}

/// aggregate.period.by_period: 期間ごとの件数と合計（fill=1 で欠けた期間を 0 で補う）
pub fn by_period(table: &[Vec<String>], unit: i64, spec: &str) -> Res<Vec<Vec<String>>> {
    by_period_body(table, unit, spec)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_PERIOD_BY_PERIOD, &[&table, &unit, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn by_period_body(table: &[Vec<String>], unit: i64, spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let u = need_unit(unit)?;
    let (start, closing, naming, fill) = period_args(spec, u)?;
    let mut dates = Vec::with_capacity(table.len());
    for r in table {
        if r.len() < 2 {
            return Err(invalid("行の列が足りません").with_code(ec::ROW_TOO_SHORT));
        }
        dates.push(pdate(&r[0])?);
    }
    let (xs, s) = col_dec(table, 1)?;
    if table.is_empty() {
        return Ok(Vec::new());
    }
    let mut agg: BTreeMap<String, (i64, i128)> = BTreeMap::new();
    for (d, x) in dates.iter().zip(xs.iter()) {
        let lab = period_label(*d, u, start, closing, naming)?;
        let e = agg.entry(lab).or_insert((0, 0));
        e.0 += 1;
        e.1 += *x as i128;
    }
    let labs: Vec<String> = if fill == 1 {
        let lo = dates.iter().copied().min().unwrap_or(0);
        let hi = dates.iter().copied().max().unwrap_or(0);
        all_labels(lo, hi, u, start, closing, naming)?
    } else {
        agg.keys().cloned().collect()
    };
    let mut out = Vec::with_capacity(labs.len());
    for lab in labs {
        let (c, t) = agg.get(&lab).copied().unwrap_or((0, 0));
        out.push(vec![lab, c.to_string(), fmt_dec(ck128(t)?, s)]);
    }
    Ok(out)
}
