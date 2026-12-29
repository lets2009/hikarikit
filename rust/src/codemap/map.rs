//! 変換表（`codemap.map.*`）。

use crate::com_error_detail::Look;
use crate::com_error_codes as com;
use crate::codemap::error_codes as ec;
use crate::bizcore::{invalid, invalid_w, range, Res};
use crate::migrate::{
    at, cell, check_table, fold_key, need_col, opt_int, parse_opts, strip, MAX_LIST,
};
use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet};

fn reason(c: i64) -> &'static str {
    match c {
        1 => "旧コードが空です",
        2 => "新コードが空です",
        3 => "同じ行が重複しています",
        4 => "同じ旧コードに別の新コードがあります（1対多）",
        5 => "旧コードと新コードが同じです",
        6 => "循環しています",
        _ => "連鎖しています（新コードがさらに別のコードに変わります）", // 7（問題の種類は 1〜7 だけ）
    }
}

struct Opts {
    missing: i64,
    dup: i64,
    fold: i64,
    header: i64,
    blank: i64,
    unmatched: i64,
    def: String,
}

fn map_opts(options: &str, allowed: &[&str]) -> Res<Opts> {
    let o = parse_opts(options, allowed, &[])?;
    let missing = opt_int(&o, "missing", 0, 3, Some(0))?;
    let dup = opt_int(&o, "dup", 0, 2, Some(0))?;
    let fold = opt_int(&o, "fold", 0, 7, Some(0))?;
    let header = opt_int(&o, "header", 0, 1, Some(0))?;
    let blank = opt_int(&o, "blank", 0, 1, Some(0))?;
    let unmatched = opt_int(&o, "unmatched", 0, 2, Some(0))?;
    let def = o.get("default");
    if missing == 3 && def.is_none() {
        return Err(invalid_w("default", "").with_code(ec::MISSING_DEFAULT));
    }
    Ok(Opts { missing, dup, fold, header, blank, unmatched, def: def.unwrap_or("").to_string() })
}

struct Entry {
    i: usize,
    old: String,
    new: String,
}

fn load_map(table: &[Vec<String>], header: i64, label: &str) -> Res<Vec<Entry>> {
    check_table(table)?;
    let mut out = Vec::with_capacity(table.len());
    for (idx, r) in table.iter().enumerate() {
        let i = idx + 1;
        if header == 1 && i == 1 {
            continue;
        }
        if r.len() < 2 {
            return Err(invalid_w(&format!("{}:{}", label, i), "").with_code(ec::SHORT_MAP_ROW));
        }
        out.push(Entry { i, old: r[0].clone(), new: r[1].clone() });
    }
    Ok(out)
}

fn index(entries: &[Entry], fold: i64) -> HashMap<String, Vec<String>> {
    let mut idx: HashMap<String, Vec<String>> = HashMap::new();
    for e in entries {
        idx.entry(fold_key(&e.old, fold)).or_default().push(e.new.clone());
    }
    idx
}

fn uniq(xs: &[String]) -> usize {
    xs.iter().collect::<HashSet<_>>().len()
}

fn lookup(code: &str, idx: &HashMap<String, Vec<String>>, o: &Opts) -> Res<String> {
    if o.blank == 1 && strip(code).is_empty() {
        return Ok(code.to_string());
    }
    let key = fold_key(code, o.fold);
    let news = match idx.get(&key) {
        Some(n) => n,
        None => {
            return match o.missing {
                0 => Err(invalid("不正な値です").with_code(ec::CODE_NOT_FOUND)),
                1 => Ok(code.to_string()),
                2 => Ok(String::new()),
                _ => Ok(o.def.clone()),
            };
        }
    };
    if uniq(news) > 1 {
        if o.dup == 0 {
            return Err(invalid("不正な値です").with_code(ec::CONFLICTING_MAPPING));
        }
        if o.dup == 1 {
            return Ok(news[0].clone());
        }
        return Ok(news[news.len() - 1].clone());
    }
    Ok(news[0].clone())
}

struct Edge {
    a: String,
    b: String,
}

/// 辺 旧→新（空・自分自身は除く）
fn graph(entries: &[Entry], fold: i64) -> Vec<Edge> {
    let mut out = Vec::new();
    for e in entries {
        let (a, b) = (fold_key(&e.old, fold), fold_key(&e.new, fold));
        if !strip(&e.old).is_empty() && !strip(&e.new).is_empty() && a != b {
            out.push(Edge { a, b });
        }
    }
    out
}

/// 強連結成分（Tarjan・再帰なし）。ノード → 成分番号 と 成分ごとの要素数。comp の挿入順（成分に入った順）も返す
fn scc(edges: &[Edge]) -> (HashMap<String, usize>, HashMap<usize, usize>, Vec<String>) {
    let mut adj: HashMap<String, Vec<String>> = HashMap::new();
    for e in edges {
        adj.entry(e.a.clone()).or_default().push(e.b.clone());
        adj.entry(e.b.clone()).or_default();
    }
    let mut index: HashMap<String, usize> = HashMap::new();
    let mut low: HashMap<String, usize> = HashMap::new();
    let mut onst: HashSet<String> = HashSet::new();
    let mut comp: HashMap<String, usize> = HashMap::new();
    let mut stack: Vec<String> = Vec::new();
    let (mut counter, mut ncomp) = (0usize, 0usize);
    let mut sizes: HashMap<usize, usize> = HashMap::new();
    let mut order: Vec<String> = Vec::new();
    let mut roots: Vec<&String> = adj.keys().collect();
    roots.sort();
    for root in roots {
        if index.contains_key(root) {
            continue;
        }
        let mut work: Vec<(String, usize)> = vec![(root.clone(), 0)];
        index.insert(root.clone(), counter);
        low.insert(root.clone(), counter);
        counter += 1;
        stack.push(root.clone());
        onst.insert(root.clone());
        while let Some((v, pi)) = work.last().cloned() {
            let nbrs = &adj[&v];
            if pi < nbrs.len() {
                let last = work.len() - 1;
                work[last] = (v.clone(), pi + 1);
                let w = nbrs[pi].clone();
                if !index.contains_key(&w) {
                    index.insert(w.clone(), counter);
                    low.insert(w.clone(), counter);
                    counter += 1;
                    stack.push(w.clone());
                    onst.insert(w.clone());
                    work.push((w, 0));
                } else if onst.contains(&w) {
                    let iw = index[&w];
                    if iw < low[&v] {
                        low.insert(v.clone(), iw);
                    }
                }
            } else {
                work.pop();
                if let Some((u, _)) = work.last() {
                    let lv = low[&v];
                    if lv < low[u] {
                        low.insert(u.clone(), lv);
                    }
                }
                if low[&v] == index[&v] {
                    let mut n = 0;
                    loop {
                        let w = stack.pop().unwrap_or_default();
                        onst.remove(&w);
                        comp.insert(w.clone(), ncomp);
                        order.push(w.clone());
                        n += 1;
                        if w == v {
                            break;
                        }
                    }
                    sizes.insert(ncomp, n);
                    ncomp += 1;
                }
            }
        }
    }
    (comp, sizes, order)
}

/// 変換表のキーのゆれをそろえる
pub fn normalize_key(code: &str, fold: i64) -> Res<String> {
    normalize_key_body(code, fold)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_NORMALIZE_KEY, &[&code, &fold]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn normalize_key_body(code: &str, fold: i64) -> Res<String> {
    if !(0..=7).contains(&fold) {
        return Err(invalid("不正な値です").with_code(com::BAD_ENUM));
    }
    Ok(fold_key(code, fold))
}

const APPLY_ALLOWED: [&str; 6] = ["missing", "default", "dup", "fold", "header", "blank"];

/// 旧コードを新コードに変える（見つからないときの扱いを選ぶ）
pub fn apply(code: &str, mp: &[Vec<String>], options: &str) -> Res<String> {
    apply_body(code, mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_APPLY, &[&code, &mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_body(code: &str, mp: &[Vec<String>], options: &str) -> Res<String> {
    let o = map_opts(options, &APPLY_ALLOWED)?;
    lookup(code, &index(&load_map(mp, o.header, "map")?, o.fold), &o)
}

/// コードの一覧をまとめて変える
pub fn apply_all(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    apply_all_body(codes, mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_APPLY_ALL, &[&codes, &mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_all_body(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    let o = map_opts(options, &APPLY_ALLOWED)?;
    if codes.len() > MAX_LIST {
        return Err(range().with_code(ec::LIST_TOO_LONG));
    }
    let idx = index(&load_map(mp, o.header, "map")?, o.fold);
    let mut out = Vec::with_capacity(codes.len());
    for (i, c) in codes.iter().enumerate() {
        match lookup(c, &idx, &o) {
            Ok(v) => out.push(v),
            Err(e) => return Err(at(&e, &(i + 1).to_string())),
        }
    }
    Ok(out)
}

/// 表の 1 列のコードを変える
pub fn apply_column(table: &[Vec<String>], col: i64, mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    apply_column_body(table, col, mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_APPLY_COLUMN, &[&table, &col, &mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn apply_column_body(table: &[Vec<String>], col: i64, mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &APPLY_ALLOWED)?;
    need_col(col)?;
    let idx = index(&load_map(mp, 0, "map")?, o.fold); // 変換表には header を付けない（header オプションはデータ表の見出し行）
    check_table(table)?;
    let mut out = Vec::with_capacity(table.len());
    for (ri0, src) in table.iter().enumerate() {
        let ri = ri0 + 1;
        let mut row = src.clone();
        if !(o.header == 1 && ri == 1) {
            let v = match lookup(cell(&row, col), &idx, &o) {
                Ok(v) => v,
                Err(e) => return Err(at(&e, &format!("{}:{}", ri, col))),
            };
            while (row.len() as i64) < col {
                row.push(String::new());
            }
            row[col as usize - 1] = v;
        }
        out.push(row);
    }
    Ok(out)
}

struct Problem {
    i: usize,
    c: i64,
    old: String,
    new: String,
}

/// 変換表の誤りを調べる（空・重複・1 対多・旧=新・循環・連鎖）
pub fn check(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    check_body(mp, options).map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_CHECK, &[&mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_body(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["fold", "header"])?;
    let ent = load_map(mp, o.header, "map")?;
    let fold = o.fold;
    let mut problems: Vec<Problem> = Vec::new();
    let mut seen: HashSet<(String, String)> = HashSet::new();
    let mut news_of: HashMap<String, HashSet<String>> = HashMap::new();
    for e in &ent {
        news_of.entry(fold_key(&e.old, fold)).or_default().insert(fold_key(&e.new, fold));
    }
    let edges = graph(&ent, fold);
    let (comp, sizes, _) = scc(&edges);
    let outgoing: HashSet<&String> = edges.iter().map(|e| &e.a).collect();
    for e in &ent {
        let (ko, kn) = (fold_key(&e.old, fold), fold_key(&e.new, fold));
        let (blank_o, blank_n) = (strip(&e.old).is_empty(), strip(&e.new).is_empty());
        let mut push = |c: i64| problems.push(Problem { i: e.i, c, old: e.old.clone(), new: e.new.clone() });
        if blank_o {
            push(1);
        }
        if blank_n {
            push(2);
        }
        if !blank_o {
            if !seen.insert((ko.clone(), kn.clone())) {
                push(3);
            }
            if news_of.get(&ko).map_or(0, |s| s.len()) > 1 {
                push(4);
            }
        }
        if !blank_o && !blank_n && ko == kn {
            push(5);
        }
        if !blank_o && !blank_n && ko != kn {
            let (cko, ckn) = (comp.get(&ko), comp.get(&kn));
            if cko.is_some_and(|c| sizes.get(c).copied().unwrap_or(0) >= 2) && cko == ckn {
                push(6);
            } else if outgoing.contains(&kn) {
                push(7);
            }
        }
    }
    problems.sort_by_key(|p| (p.i, p.c));
    Ok(problems
        .iter()
        .map(|p| vec![p.i.to_string(), p.old.clone(), p.new.clone(), p.c.to_string(), reason(p.c).to_string()])
        .collect())
}

/// 変換表の循環を見つける
pub fn find_cycles(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    find_cycles_body(mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_FIND_CYCLES, &[&mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn find_cycles_body(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["fold", "header"])?;
    let edges = graph(&load_map(mp, o.header, "map")?, o.fold);
    let (comp, sizes, order) = scc(&edges);
    let mut groups: BTreeMap<usize, Vec<String>> = BTreeMap::new();
    for node in &order {
        let c = comp[node];
        if sizes[&c] >= 2 {
            groups.entry(c).or_default().push(node.clone());
        }
    }
    let mut ordered: Vec<Vec<String>> = groups.into_values().collect();
    for g in ordered.iter_mut() {
        g.sort();
    }
    ordered.sort_by(|a, b| a[0].cmp(&b[0]));
    let mut out = Vec::new();
    for (n, mem) in ordered.iter().enumerate() {
        for x in mem {
            out.push(vec![(n + 1).to_string(), x.clone()]);
        }
    }
    Ok(out)
}

/// 多対 1（別の旧コードが同じ新コードになる）を見つける
pub fn many_to_one(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    many_to_one_body(mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_MANY_TO_ONE, &[&mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn many_to_one_body(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["fold", "header"])?;
    let mut by_new: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    for e in load_map(mp, o.header, "map")? {
        by_new.entry(e.new.clone()).or_default().insert(fold_key(&e.old, o.fold));
    }
    let mut out = Vec::new();
    for (n, olds) in &by_new {
        if olds.len() >= 2 {
            for old in olds {
                out.push(vec![n.clone(), old.clone()]);
            }
        }
    }
    Ok(out)
}

/// 1 対多（同じ旧コードに別の新コードがある）を見つける
pub fn one_to_many(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    one_to_many_body(mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_ONE_TO_MANY, &[&mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn one_to_many_body(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["fold", "header"])?;
    let mut by_old: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    for e in load_map(mp, o.header, "map")? {
        by_old.entry(fold_key(&e.old, o.fold)).or_default().insert(e.new.clone());
    }
    let mut out = Vec::new();
    for (k, news) in &by_old {
        if news.len() >= 2 {
            for n in news {
                out.push(vec![k.clone(), n.clone()]);
            }
        }
    }
    Ok(out)
}

/// 新から旧への表にひっくり返す
pub fn invert(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    invert_body(mp, options).map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_INVERT, &[&mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn invert_body(mp: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["dup", "header"])?;
    let mut order: Vec<String> = Vec::new();
    let mut olds: HashMap<String, Vec<String>> = HashMap::new();
    for e in load_map(mp, o.header, "map")? {
        if strip(&e.old).is_empty() || strip(&e.new).is_empty() {
            return Err(invalid_w(&format!("map:{}", e.i), "").with_code(ec::BLANK_CODE_IN_MAP));
        }
        let list = olds.entry(e.new.clone()).or_insert_with(|| {
            order.push(e.new.clone());
            Vec::new()
        });
        if !list.contains(&e.old) {
            list.push(e.old.clone());
            if list.len() > 1 && o.dup == 0 {
                return Err(invalid_w(&format!("map:{}", e.i), "").with_code(ec::CONFLICTING_MAPPING));
            }
        }
    }
    let mut out = Vec::new();
    for n in &order {
        let l = &olds[n];
        let v = if o.dup == 2 { &l[l.len() - 1] } else { &l[0] };
        out.push(vec![n.clone(), v.clone()]);
    }
    Ok(out)
}

/// 変換表に無いコード（抜け）を探す
pub fn unmapped(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    unmapped_body(codes, mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_UNMAPPED, &[&codes, &mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn unmapped_body(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    let o = map_opts(options, &["fold", "header"])?;
    if codes.len() > MAX_LIST {
        return Err(range().with_code(ec::LIST_TOO_LONG));
    }
    let keys: HashSet<String> = load_map(mp, o.header, "map")?.iter().map(|e| fold_key(&e.old, o.fold)).collect();
    let mut out = Vec::new();
    let mut seen: HashSet<String> = HashSet::new();
    for c in codes {
        let k = fold_key(c, o.fold);
        if !keys.contains(&k) && seen.insert(k.clone()) {
            out.push(k);
        }
    }
    Ok(out)
}

/// 使われていない旧コードを探す
pub fn unused(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    unused_body(codes, mp, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_UNUSED, &[&codes, &mp, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn unused_body(codes: &[String], mp: &[Vec<String>], options: &str) -> Res<Vec<String>> {
    let o = map_opts(options, &["fold", "header"])?;
    if codes.len() > MAX_LIST {
        return Err(range().with_code(ec::LIST_TOO_LONG));
    }
    let used: HashSet<String> = codes.iter().map(|c| fold_key(c, o.fold)).collect();
    let mut out = Vec::new();
    let mut seen: HashSet<String> = HashSet::new();
    for e in load_map(mp, o.header, "map")? {
        let k = fold_key(&e.old, o.fold);
        if !used.contains(&k) && seen.insert(k.clone()) {
            out.push(k);
        }
    }
    Ok(out)
}

/// 2 つの変換表をつなぐ（旧→中間→新）
pub fn compose(a: &[Vec<String>], b: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    compose_body(a, b, options)
        .map_err(|e| e.look(crate::codemap::error_codes::LOOK_MAP_COMPOSE, &[&a, &b, &options]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn compose_body(a: &[Vec<String>], b: &[Vec<String>], options: &str) -> Res<Vec<Vec<String>>> {
    let o = map_opts(options, &["unmatched", "dup", "fold"])?;
    let idx = index(&load_map(b, 0, "b")?, o.fold);
    let mut out = Vec::new();
    for e in load_map(a, 0, "a")? {
        match idx.get(&fold_key(&e.new, o.fold)) {
            None => match o.unmatched {
                0 => continue,
                1 => out.push(vec![e.old.clone(), e.new.clone()]),
                _ => return Err(invalid_w(&format!("a:{}", e.i), "").with_code(ec::UNMATCHED_MIDDLE)),
            },
            Some(news) => {
                if uniq(news) > 1 {
                    if o.dup == 0 {
                        return Err(invalid_w(&format!("a:{}", e.i), "").with_code(ec::CONFLICTING_MAPPING));
                    }
                    let v = if o.dup == 1 { &news[0] } else { &news[news.len() - 1] };
                    out.push(vec![e.old.clone(), v.clone()]);
                } else {
                    out.push(vec![e.old.clone(), news[0].clone()]);
                }
            }
        }
    }
    Ok(out)
}
