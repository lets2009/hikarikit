//! 差分（`delta.diff.*`）。

use crate::com_error_detail::Look;
use crate::delta::error_codes as ec;
use crate::bizcore::{invalid_w, Res};
use crate::migrate::{cell, check_table, dec_cmp, opt_cols, opt_int, parse_cols, parse_opts, read_number, strip, width, MAX_COLS};
use std::collections::BTreeMap;

struct Spec {
    key: Vec<i64>,
    cols: Option<Vec<i64>>,
    header: i64,
    dupkey: i64,
    trim: i64,
    num: Vec<i64>,
}

fn delta_spec(text: &str) -> Res<Spec> {
    let o = parse_opts(text, &["key", "cols", "header", "dupkey", "trim", "num"], &["key"])?;
    let key = parse_cols(o.get("key").unwrap_or(""), "key", 20)?;
    let cols = opt_cols(&o, "cols", MAX_COLS as usize)?;
    if let Some(cs) = &cols {
        if cs.iter().any(|c| key.contains(c)) {
            return Err(invalid_w("cols", "").with_code(ec::COLS_OVERLAP_KEY));
        }
    }
    let num = opt_cols(&o, "num", MAX_COLS as usize)?.unwrap_or_default();
    Ok(Spec {
        key,
        cols,
        header: opt_int(&o, "header", 0, 1, Some(0))?,
        dupkey: opt_int(&o, "dupkey", 0, 2, Some(0))?,
        trim: opt_int(&o, "trim", 0, 1, Some(0))?,
        num,
    })
}

struct Keyed<'a> {
    k: Vec<String>,
    row: &'a [String],
}

/// キーの順に並べた [(キーの組, 行)]。同じキーは dupkey: 0 !INVALID@label:行・1 最初の行・2 最後の行。並べ替えは安定
fn load_keyed<'a>(table: &'a [Vec<String>], s: &Spec, label: &str) -> Res<Vec<Keyed<'a>>> {
    check_table(table)?;
    let mut items: Vec<(Vec<String>, usize, &'a [String])> = Vec::with_capacity(table.len());
    for (idx, r) in table.iter().enumerate() {
        let i = idx + 1;
        if s.header == 1 && i == 1 {
            continue;
        }
        let k: Vec<String> = s
            .key
            .iter()
            .map(|&c| {
                let v = cell(r, c);
                if s.trim == 1 {
                    strip(v).to_string()
                } else {
                    v.to_string()
                }
            })
            .collect();
        items.push((k, i, r));
    }
    items.sort_by(|a, b| a.0.cmp(&b.0));
    let mut out: Vec<Keyed<'a>> = Vec::new();
    let mut dups: Vec<usize> = Vec::new();
    for (k, i, row) in items {
        if out.last().is_some_and(|l| l.k == k) {
            dups.push(i);
            if s.dupkey == 2 {
                let n = out.len() - 1;
                out[n] = Keyed { k, row };
            }
            continue;
        }
        out.push(Keyed { k, row });
    }
    if !dups.is_empty() && s.dupkey == 0 {
        let mn = dups.iter().min().copied().unwrap_or(0);
        return Err(invalid_w(&format!("{}:{}", label, mn), "").with_code(ec::DUPLICATE_KEY)); // 2 回目以降の行のうち、いちばん若い行
    }
    Ok(out)
}

fn cells_equal(a: &str, b: &str, trim: bool, numeric: bool) -> bool {
    let (a, b) = if trim { (strip(a), strip(b)) } else { (a, b) };
    if numeric {
        if a.is_empty() && b.is_empty() {
            return true;
        }
        return match (read_number(a, 0), read_number(b, 0)) {
            (Ok(x), Ok(y)) => dec_cmp(&x, &y) == 0,
            _ => a == b,
        };
    }
    a == b
}

struct Event<'a> {
    kind: char, // 'D' 'A' 'C' 'U'
    ra: &'a [String],
    rb: &'a [String],
    has_b: bool,
    ch: Vec<i64>,
}

fn compute<'a>(before: &'a [Vec<String>], after: &'a [Vec<String>], spec_text: &str) -> Res<(Vec<Event<'a>>, Vec<i64>)> {
    let s = delta_spec(spec_text)?;
    let a = load_keyed(before, &s, "before")?;
    let b = load_keyed(after, &s, "after")?;
    let w = width(before).max(width(after));
    let cmp_cols: Vec<i64> = match &s.cols {
        Some(c) => c.clone(),
        None => (1..=w as i64).filter(|c| !s.key.contains(c)).collect(),
    };
    let mut events: Vec<Event> = Vec::new();
    let (mut i, mut j) = (0, 0);
    let empty: &[String] = &[];
    while i < a.len() || j < b.len() {
        if j >= b.len() || (i < a.len() && a[i].k < b[j].k) {
            events.push(Event { kind: 'D', ra: a[i].row, rb: empty, has_b: false, ch: vec![] });
            i += 1;
        } else if i >= a.len() || b[j].k < a[i].k {
            events.push(Event { kind: 'A', ra: empty, rb: b[j].row, has_b: true, ch: vec![] });
            j += 1;
        } else {
            let (ra, rb) = (a[i].row, b[j].row);
            let ch: Vec<i64> = cmp_cols
                .iter()
                .copied()
                .filter(|&c| !cells_equal(cell(ra, c), cell(rb, c), s.trim == 1, s.num.contains(&c)))
                .collect();
            let kind = if ch.is_empty() { 'U' } else { 'C' };
            events.push(Event { kind, ra, rb, has_b: true, ch });
            i += 1;
            j += 1;
        }
    }
    Ok((events, s.key))
}

/// 前後の表の差分（追加・変更の列・削除）
pub fn diff(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    diff_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_DIFF, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn diff_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    let (events, key) = compute(before, after, spec_text)?;
    let mut out = Vec::new();
    for e in &events {
        let src = if e.has_b { e.rb } else { e.ra };
        let keycells: Vec<String> = key.iter().map(|&c| cell(src, c).to_string()).collect();
        match e.kind {
            'A' | 'D' => {
                let mut r = vec![e.kind.to_string(), "0".to_string(), String::new(), String::new()];
                r.extend(keycells);
                out.push(r);
            }
            'C' => {
                for &c in &e.ch {
                    let mut r = vec!["C".to_string(), c.to_string(), cell(e.ra, c).to_string(), cell(e.rb, c).to_string()];
                    r.extend(keycells.iter().cloned());
                    out.push(r);
                }
            }
            _ => {}
        }
    }
    Ok(out)
}

fn rows_of(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str, kind: char, use_after: bool) -> Res<Vec<Vec<String>>> {
    let (events, _) = compute(before, after, spec_text)?;
    Ok(events
        .iter()
        .filter(|e| e.kind == kind)
        .map(|e| if use_after { e.rb.to_vec() } else { e.ra.to_vec() })
        .collect())
}

/// 追加された行
pub fn added(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    added_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_ADDED, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn added_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    rows_of(before, after, spec_text, 'A', true)
}

/// 削除された行
pub fn deleted(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    deleted_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_DELETED, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn deleted_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    rows_of(before, after, spec_text, 'D', false)
}

/// 変更された行（後の姿）
pub fn changed_rows(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    changed_rows_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_CHANGED_ROWS, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn changed_rows_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    rows_of(before, after, spec_text, 'C', true)
}

/// 追加・変更・削除・変更なしの件数
pub fn summary(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<i64>> {
    summary_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_SUMMARY, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn summary_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<i64>> {
    let (events, _) = compute(before, after, spec_text)?;
    let count = |k: char| events.iter().filter(|e| e.kind == k).count() as i64;
    Ok(vec![count('A'), count('C'), count('D'), count('U')])
}

/// 列ごとの変更の件数
pub fn changed_columns(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    changed_columns_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_CHANGED_COLUMNS, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn changed_columns_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<Vec<Vec<String>>> {
    let (events, _) = compute(before, after, spec_text)?;
    let mut cnt: BTreeMap<i64, i64> = BTreeMap::new();
    for e in &events {
        for &c in &e.ch {
            *cnt.entry(c).or_insert(0) += 1;
        }
    }
    Ok(cnt.iter().map(|(c, n)| vec![c.to_string(), n.to_string()]).collect())
}

/// 前後で差分が無いか
pub fn is_same(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<bool> {
    is_same_body(before, after, spec_text)
        .map_err(|e| e.look(crate::delta::error_codes::LOOK_DIFF_IS_SAME, &[&before, &after, &spec_text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_same_body(before: &[Vec<String>], after: &[Vec<String>], spec_text: &str) -> Res<bool> {
    let (events, _) = compute(before, after, spec_text)?;
    Ok(events.iter().all(|e| e.kind == 'U'))
}
