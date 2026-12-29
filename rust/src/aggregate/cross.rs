//! aggregate.cross: クロス集計。

use crate::com_error_detail::Look;
use crate::aggregate::error_codes as ec;
use super::util::col_dec;
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, N_MAX};
use crate::bizcore::{invalid, invalid_w, parse_spec, spec_int, IntOpt, Res};
use std::collections::HashMap;

const CROSS_KNOWN: [&str; 4] = ["agg", "order", "total", "label"];

/// 文字列のキーを出てきた順に番号づけして集める
fn intern(keys: &mut Vec<String>, map: &mut HashMap<String, usize>, k: &str) -> usize {
    if let Some(&i) = map.get(k) {
        return i;
    }
    let i = keys.len();
    keys.push(k.to_string());
    map.insert(k.to_string(), i);
    i
}

/// 並べる順（first は出てきた順・asc は昇順）の番号の並び
fn order_idx(keys: &[String], order: &str) -> Vec<usize> {
    let mut idx: Vec<usize> = (0..keys.len()).collect();
    if order != "first" {
        idx.sort_by(|&a, &b| keys[a].cmp(&keys[b]));
    }
    idx
}

/// aggregate.cross.crosstab: 行キー × 列キーの合計（agg=sum）か件数（agg=count）
pub fn crosstab(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    crosstab_body(table, spec)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_CROSS_CROSSTAB, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn crosstab_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let rows = table;
    let sp = parse_spec(spec, &CROSS_KNOWN, &[])?;
    let agg = sp.get("agg").unwrap_or("sum");
    let order = sp.get("order").unwrap_or("first");
    let total = spec_int(&sp, "total", IntOpt::new(0, 1, Some(0)))?;
    let label = sp.get("label").unwrap_or("合計");
    if agg != "sum" && agg != "count" {
        return Err(invalid_w("agg", "agg は sum か count です").with_code(ec::BAD_AGG));
    }
    if order != "first" && order != "asc" {
        return Err(invalid_w("order", "order は first か asc です").with_code(ec::BAD_ORDER));
    }
    let need = if agg == "sum" { 3 } else { 2 };
    if rows.iter().any(|r| r.len() < need) {
        return Err(invalid("行の列が足りません").with_code(ec::ROW_TOO_SHORT));
    }
    let is_sum = agg == "sum";
    let (xs, s) = if is_sum { col_dec(rows, 2)? } else { (vec![0; rows.len()], 0) };
    if rows.is_empty() {
        return Ok(Vec::new());
    }
    let (mut rk, mut ck_) = (Vec::new(), Vec::new());
    let (mut rmap, mut cmap) = (HashMap::new(), HashMap::new());
    let mut cell: HashMap<(usize, usize), i128> = HashMap::new();
    for (r, x) in rows.iter().zip(xs.iter()) {
        let a = intern(&mut rk, &mut rmap, &r[0]);
        let b = intern(&mut ck_, &mut cmap, &r[1]);
        *cell.entry((a, b)).or_insert(0) += if is_sum { *x as i128 } else { 1 };
    }
    let ri = order_idx(&rk, order);
    let ci = order_idx(&ck_, order);
    let f = |v: i128| -> Res<String> {
        let a = ck128(v)?;
        Ok(if is_sum { fmt_dec(a, s) } else { a.to_string() })
    };
    let mut head = vec![String::new()];
    head.extend(ci.iter().map(|&j| ck_[j].clone()));
    if total == 1 {
        head.push(label.to_string());
    }
    let mut out = vec![head];
    let mut coltot = vec![0i128; ci.len()];
    let mut grand: i128 = 0;
    for &i in &ri {
        let mut line = vec![rk[i].clone()];
        let mut rt: i128 = 0;
        for (j, &cj) in ci.iter().enumerate() {
            let v = cell.get(&(i, cj)).copied().unwrap_or(0);
            line.push(f(v)?);
            rt += v;
            coltot[j] += v;
        }
        grand += rt;
        if total == 1 {
            line.push(f(rt)?);
        }
        out.push(line);
    }
    if total == 1 {
        let mut line = vec![label.to_string()];
        for v in &coltot {
            line.push(f(*v)?);
        }
        line.push(f(grand)?);
        out.push(line);
    }
    Ok(out)
}
