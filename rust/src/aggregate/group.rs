//! aggregate.group: キーごとの集計。

use crate::com_error_detail::Look;
use crate::aggregate::error_codes as ec;
use super::util::col_dec;
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, scaled_div, DIG_FRAC, N_MAX};
use crate::bizcore::{invalid_w, parse_spec, spec_int, Big, IntOpt, Res};
use std::collections::HashMap;

const GROUP_KNOWN: [&str; 3] = ["order", "digits", "mode"];

/// 1 つのキーの集計の途中経過
struct Acc {
    key: String,
    n: i64,
    sum: i128,
    min: i64,
    max: i64,
}

/// aggregate.group.group_by: キーごとの [キー, 件数, 合計, 最小, 最大, 平均]
pub fn group_by(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    group_by_body(table, spec)
        .map_err(|e| e.look(crate::aggregate::error_codes::LOOK_GROUP_GROUP_BY, &[&table, &spec]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn group_by_body(table: &[Vec<String>], spec: &str) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let rows = table;
    let sp = parse_spec(spec, &GROUP_KNOWN, &[])?;
    let order = sp.get("order").unwrap_or("first");
    let d = spec_int(&sp, "digits", IntOpt::new(0, DIG_FRAC as i64, Some(2)))?;
    let m = spec_int(&sp, "mode", IntOpt::new(0, 3, Some(1)))?;
    if order != "first" && order != "asc" {
        return Err(invalid_w("order", "order は first か asc です").with_code(ec::BAD_ORDER));
    }
    let (xs, s) = col_dec(rows, 1)?;
    if rows.is_empty() {
        return Ok(Vec::new());
    }
    let mut accs: Vec<Acc> = Vec::new();
    let mut map: HashMap<&str, usize> = HashMap::new();
    for (r, &x) in rows.iter().zip(xs.iter()) {
        let i = *map.entry(r[0].as_str()).or_insert_with(|| {
            accs.push(Acc { key: r[0].clone(), n: 0, sum: 0, min: x, max: x });
            accs.len() - 1
        });
        let a = &mut accs[i];
        a.n += 1;
        a.sum += x as i128;
        a.min = a.min.min(x);
        a.max = a.max.max(x);
    }
    if order != "first" {
        accs.sort_by(|a, b| a.key.cmp(&b.key));
    }
    let mut out = Vec::with_capacity(accs.len());
    for a in &accs {
        let avg = scaled_div(&Big::from_i128(a.sum), &Big::from_i64(a.n), s as i64, d, m as i32)?;
        out.push(vec![
            a.key.clone(),
            a.n.to_string(),
            fmt_dec(ck128(a.sum)?, s),
            fmt_dec(a.min, s),
            fmt_dec(a.max, s),
            fmt_dec(avg, d as usize),
        ]);
    }
    Ok(out)
}
