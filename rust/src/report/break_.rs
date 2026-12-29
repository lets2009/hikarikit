//! report.break: キーが変わる所（小計・合計の行、切れ目の段、累計）。

use crate::com_error_detail::Look;
use crate::report::error_codes as ec;
use super::util::{cols, levels, rect, KEY_MAX};
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, parse_dec, rescale, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, spec_int, IntOpt, Res};

const BREAK_KNOWN: [&str; 15] = [
    "keys", "sum", "grand", "labelcol", "single", "detail", "g", "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8",
];
const RUN_KNOWN: [&str; 2] = ["keys", "sum"];

/// 小計・合計の行を 1 つ作る（level 1〜K は小計、0 は全体の合計）
#[allow(clippy::too_many_arguments)]
fn total_row(
    level: usize,
    i_last: usize,
    rows: &[Vec<String>],
    w: usize,
    keys: &[usize],
    sums: &[usize],
    sc: &[usize],
    acc: &[Vec<i128>],
    labelcol: Option<usize>,
    labels: &[String],
    glabel: &str,
) -> Res<Vec<String>> {
    let mut row = vec![String::new(); w];
    for &k in keys.iter().take(level) {
        row[k - 1] = rows[i_last][k - 1].clone();
    }
    for (ci, &c) in sums.iter().enumerate() {
        row[c - 1] = fmt_dec(ck128(acc[level][ci])?, sc[ci]);
    }
    if let Some(lc) = labelcol {
        row[lc - 1] = if level >= 1 { labels[level - 1].clone() } else { glabel.to_string() };
    }
    let mut out = Vec::with_capacity(w + 1);
    out.push(if level >= 1 { format!("S{}", level) } else { "G".to_string() });
    out.extend(row);
    Ok(out)
}

/// report.break.insert_totals: キーが変わる所に小計・合計の行を差し込む
pub fn insert_totals(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    insert_totals_body(table, spec)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_BREAK_INSERT_TOTALS, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn insert_totals_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let rows = table;
    let sp = parse_spec(spec, &BREAK_KNOWN, &[])?;
    let keys = cols(sp.get("keys").unwrap_or(""), "keys")?;
    let sums = cols(sp.get("sum").unwrap_or(""), "sum")?;
    let grand = spec_int(&sp, "grand", IntOpt::new(0, 1, Some(1)))?;
    let single = spec_int(&sp, "single", IntOpt::new(0, 1, Some(1)))?;
    let detail = spec_int(&sp, "detail", IntOpt::new(0, 1, Some(1)))?;
    let mut labelcol: Option<usize> = None;
    if let Some(lc) = sp.get("labelcol") {
        let lcs = cols(lc, "labelcol")?;
        if lcs.len() != 1 {
            return Err(invalid_w("labelcol", "labelcol は列 1 つです").with_code(ec::BAD_LABEL_COLUMN));
        }
        labelcol = Some(lcs[0]);
    }
    if keys.len() > KEY_MAX {
        return Err(invalid_w("keys", "キーは 8 つまでです").with_code(ec::TOO_MANY_KEYS));
    }
    if keys.iter().any(|k| sums.contains(k)) {
        return Err(invalid_w("sum", "キーの列は合計できません").with_code(ec::SUM_KEY_OVERLAP));
    }
    if let Some(lc) = labelcol {
        if keys.contains(&lc) || sums.contains(&lc) {
            return Err(invalid_w("labelcol", "見出しの列がキー・合計の列と重なっています").with_code(ec::BAD_LABEL_COLUMN));
        }
    }
    let n_keys = keys.len();
    let mut labels: Vec<String> = Vec::with_capacity(n_keys);
    for j in 1..=n_keys {
        labels.push(sp.get(&format!("s{}", j)).unwrap_or("小計").to_string());
    }
    let glabel = sp.get("g").unwrap_or("合計").to_string();
    for name in sp.names() {
        if let Some(rest) = name.strip_prefix('s') {
            if super::util::digits(rest) {
                let v: usize = rest.parse().unwrap_or(usize::MAX);
                if v > n_keys {
                    return Err(invalid_w(name, "キーの数より大きい段の見出しです").with_code(ec::BAD_LEVEL_LABEL));
                }
            }
        }
    }
    let w = rect(rows)?;
    for &c in keys.iter().chain(sums.iter()).chain(labelcol.iter()) {
        if c > w {
            return Err(invalid("列番号が列数を超えています").with_code(ec::COLUMN_OUT_OF_TABLE));
        }
    }
    if rows.is_empty() {
        return Ok(Vec::new());
    }
    // 合計する列ごとの桁数
    let mut sc: Vec<usize> = Vec::with_capacity(sums.len());
    let mut xs: Vec<Vec<i64>> = Vec::with_capacity(sums.len());
    for &c in &sums {
        let mut ps = Vec::with_capacity(rows.len());
        for r in rows {
            ps.push(parse_dec(&r[c - 1])?);
        }
        let s = ps.iter().map(|p| p.1).max().unwrap_or(0);
        sc.push(s);
        let mut v = Vec::with_capacity(ps.len());
        for (m, s0) in ps {
            v.push(rescale(m, s0, s)?);
        }
        xs.push(v);
    }
    let lv = levels(rows, &keys);
    let n = rows.len();
    let mut out: Vec<Vec<String>> = Vec::new();
    // 段ごとの小計の積み上げ（0 番目は全体の合計）。積み上げは i128 で持ち、出力する分だけ答えとして確かめる
    let mut acc: Vec<Vec<i128>> = vec![vec![0i128; sums.len()]; n_keys + 1];
    let mut cnt: Vec<usize> = vec![0; n_keys + 1];

    for i in 0..n {
        if i > 0 && lv[i] > 0 {
            for lev in (lv[i] as usize..=n_keys).rev() {
                if cnt[lev] >= 2 || single == 1 {
                    out.push(total_row(lev, i - 1, rows, w, &keys, &sums, &sc, &acc, labelcol, &labels, &glabel)?);
                }
                acc[lev] = vec![0i128; sums.len()];
                cnt[lev] = 0;
            }
        }
        if detail == 1 {
            let mut d = Vec::with_capacity(w + 1);
            d.push("D".to_string());
            d.extend(rows[i].iter().cloned());
            out.push(d);
        }
        for lev in 0..=n_keys {
            for (ci, x) in xs.iter().enumerate() {
                acc[lev][ci] += x[i] as i128;
            }
            cnt[lev] += 1;
        }
    }
    for lev in (1..=n_keys).rev() {
        if cnt[lev] >= 2 || single == 1 {
            out.push(total_row(lev, n - 1, rows, w, &keys, &sums, &sc, &acc, labelcol, &labels, &glabel)?);
        }
        acc[lev] = vec![0i128; sums.len()];
        cnt[lev] = 0;
    }
    if grand == 1 {
        out.push(total_row(0, n - 1, rows, w, &keys, &sums, &sc, &acc, labelcol, &labels, &glabel)?);
    }
    Ok(out)
}

/// report.break.break_levels: 各行の切れ目の段（0 は切れない）
pub fn break_levels(table: &[Vec<String>], keys: &str) -> Res<Vec<i64>> {
    break_levels_body(table, keys)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_BREAK_BREAK_LEVELS, &[&table, &keys]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn break_levels_body(table: &[Vec<String>], keys: &str) -> Res<Vec<i64>> {
    need_rows(table.len(), N_MAX)?;
    let ks = cols(keys, "keys")?;
    if ks.len() > KEY_MAX {
        return Err(invalid_w("keys", "キーは 8 つまでです").with_code(ec::TOO_MANY_KEYS));
    }
    let w = rect(table)?;
    if ks.iter().any(|&k| k > w) {
        return Err(invalid("列番号が列数を超えています").with_code(ec::COLUMN_OUT_OF_TABLE));
    }
    Ok(levels(table, &ks))
}

/// report.break.running_total: キーごとの累計（キーが変わると 0 から）
pub fn running_total(table: &[Vec<String>], spec: &str) -> Res<Vec<String>> {
    running_total_body(table, spec)
        .map_err(|e| e.look(crate::report::error_codes::LOOK_BREAK_RUNNING_TOTAL, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn running_total_body(table: &[Vec<String>], spec: &str) -> Res<Vec<String>> {
    need_rows(table.len(), N_MAX)?;
    let rows = table;
    let sp = parse_spec(spec, &RUN_KNOWN, &[])?;
    let keys = cols(sp.get("keys").unwrap_or(""), "keys")?;
    let sc = cols(sp.get("sum").unwrap_or(""), "sum")?;
    if sc.len() != 1 {
        return Err(invalid_w("sum", "sum は列 1 つです").with_code(ec::BAD_SUM_COUNT));
    }
    if keys.len() > KEY_MAX {
        return Err(invalid_w("keys", "キーは 8 つまでです").with_code(ec::TOO_MANY_KEYS));
    }
    let w = rect(rows)?;
    if keys.iter().chain(sc.iter()).any(|&k| k > w) {
        return Err(invalid("列番号が列数を超えています").with_code(ec::COLUMN_OUT_OF_TABLE));
    }
    let mut ps = Vec::with_capacity(rows.len());
    for r in rows {
        ps.push(parse_dec(&r[sc[0] - 1])?);
    }
    let s = ps.iter().map(|p| p.1).max().unwrap_or(0);
    let mut xs = Vec::with_capacity(ps.len());
    for (m, s0) in ps {
        xs.push(rescale(m, s0, s)?);
    }
    let lv = levels(rows, &keys);
    let mut out = Vec::with_capacity(xs.len());
    let mut t: i128 = 0;
    for (i, x) in xs.iter().enumerate() {
        if lv[i] > 0 {
            t = 0;
        }
        t += *x as i128;
        out.push(fmt_dec(ck128(t)?, s));
    }
    Ok(out)
}
