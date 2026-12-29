//! tree.tree: 親子の表。表は `子|親|…`（親が空なら根。3 列目は path なら表示名・rollup なら値）。

use crate::com_error_detail::{Lit, Look};
use crate::com_error_codes as com;
use crate::tree::error_codes as ec;
use super::load::{load, Loaded};
use crate::bizcore::scaled::{ck128, fmt_dec, need_rows, parse_dec, rescale, N_MAX};
use crate::bizcore::{invalid, range_msg, Res};

/// dfs_order の番号の長さの合計の上限（深い木で番号が 2 乗に増えるのを防ぐ）
const OUTLINE_CHARS: usize = 10_000_000;

/// 深さ優先（先に親）の 1 件: (番号, 深さ（根が 1）, 番号の文字列)
type Visit = (usize, i64, Option<String>);

/// 兄弟の並び（sort=1 なら id の順）にした (根, 子)
fn sorted_kids(t: &Loaded, sort: i64) -> (Vec<usize>, Vec<Vec<usize>>) {
    if sort == 0 {
        return (t.roots.clone(), t.kids.clone());
    }
    let key = |v: &Vec<usize>| {
        let mut w = v.clone();
        w.sort_by(|&a, &b| t.ids[a].cmp(t.ids[b]));
        w
    };
    (key(&t.roots), t.kids.iter().map(key).collect())
}

/// 深さ優先（先に親）の並び。nums なら番号 `1.2.3` も作る
fn preorder(t: &Loaded, sort: i64, nums: bool) -> Res<Vec<Visit>> {
    let (roots, kids) = sorted_kids(t, sort);
    let mut out: Vec<Visit> = Vec::new();
    let mut stack: Vec<Visit> = Vec::new();
    let mut used: usize = 0;
    for i in (0..roots.len()).rev() {
        stack.push((roots[i], 1, if nums { Some((i + 1).to_string()) } else { None }));
    }
    while let Some((k, dep, num)) = stack.pop() {
        let ch = &kids[k];
        for i in (0..ch.len()).rev() {
            let mut nn = None;
            if let Some(num) = &num {
                let s = format!("{}.{}", num, i + 1);
                used += s.chars().count();
                if used > OUTLINE_CHARS {
                    return Err(range_msg("番号が長すぎます").with_code(ec::OUTLINE_TOO_LONG));
                }
                nn = Some(s);
            }
            stack.push((ch[i], dep + 1, nn));
        }
        out.push((k, dep, num));
    }
    Ok(out)
}

/// id が表にあるか確かめて番号を返す（無ければ !INVALID）
fn need(t: &Loaded, k: &str) -> Res<usize> {
    t.index.get(k).copied().ok_or_else(|| invalid("表に無い id です").with_code(ec::UNKNOWN_ID))
}

/// 表を読む（行数の上限・重複と循環の検査つき）
fn tree_of(table: &[Vec<String>]) -> Res<Loaded<'_>> {
    need_rows(table.len(), N_MAX)?;
    load(table, false)
}

/// k の子孫（k を含まない）を深さ優先で
fn descend(t: &Loaded, k: usize) -> Vec<usize> {
    let mut out = Vec::new();
    let mut stack: Vec<usize> = t.kids[k].iter().rev().copied().collect();
    while let Some(u) = stack.pop() {
        out.push(u);
        stack.extend(t.kids[u].iter().rev());
    }
    out
}

/// k の祖先（近い親から根へ）
fn up(t: &Loaded, k: usize) -> Vec<usize> {
    let mut out = Vec::new();
    let mut p = t.par[k];
    while let Some(x) = p {
        out.push(x);
        p = t.par[x];
    }
    out
}

/// 0 か 1 であることを確かめる
fn need01(v: i64) -> Res<i64> {
    if !(0..=1).contains(&v) {
        return Err(invalid("0 か 1 です").with_code(com::BAD_ENUM));
    }
    Ok(v)
}

/// 番号の一覧 → id の一覧
fn names(t: &Loaded, v: &[usize]) -> Vec<String> {
    v.iter().map(|&i| t.ids[i].to_string()).collect()
}

/// tree.tree.check: 重複・親なし・循環の診断（種類|id|詳細）
pub fn check(table: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    check_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_CHECK, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn check_body(table: &[Vec<String>]) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    let t = load(table, true)?;
    let mut out = Vec::new();
    for i in 0..t.ids.len() {
        if t.dups[i] > 1 {
            out.push(vec!["DUPLICATE".to_string(), t.ids[i].to_string(), t.dups[i].to_string()]);
        }
    }
    for &i in &t.orphans {
        out.push(vec!["ORPHAN".to_string(), t.ids[i].to_string(), t.rawpar[i].to_string()]);
    }
    for i in 0..t.ids.len() {
        if t.cyc[i] {
            out.push(vec!["CYCLE".to_string(), t.ids[i].to_string(), String::new()]);
        }
    }
    Ok(out)
}

/// tree.tree.has_cycle: 循環があるか
pub fn has_cycle(table: &[Vec<String>]) -> Res<bool> {
    has_cycle_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_HAS_CYCLE, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn has_cycle_body(table: &[Vec<String>]) -> Res<bool> {
    need_rows(table.len(), N_MAX)?;
    Ok(load(table, true)?.cyc.iter().any(|&c| c))
}

/// tree.tree.cycle_members: 循環に含まれる id（出てきた順）
pub fn cycle_members(table: &[Vec<String>]) -> Res<Vec<String>> {
    cycle_members_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_CYCLE_MEMBERS, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn cycle_members_body(table: &[Vec<String>]) -> Res<Vec<String>> {
    need_rows(table.len(), N_MAX)?;
    let t = load(table, true)?;
    Ok((0..t.ids.len()).filter(|&i| t.cyc[i]).map(|i| t.ids[i].to_string()).collect())
}

/// tree.tree.roots: 根の id
pub fn roots(table: &[Vec<String>]) -> Res<Vec<String>> {
    roots_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_ROOTS, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn roots_body(table: &[Vec<String>]) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    Ok(names(&t, &t.roots))
}

/// tree.tree.orphans: 親が表に無い行の id
pub fn orphans(table: &[Vec<String>]) -> Res<Vec<String>> {
    orphans_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_ORPHANS, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn orphans_body(table: &[Vec<String>]) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    Ok(names(&t, &t.orphans))
}

/// tree.tree.children: 子の id（表の順）
pub fn children(table: &[Vec<String>], id_: &str) -> Res<Vec<String>> {
    children_body(table, id_).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_CHILDREN, &[&table, &id_]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn children_body(table: &[Vec<String>], id_: &str) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    Ok(names(&t, &t.kids[k]))
}

/// tree.tree.descendants: 子孫の id（深さ優先）
pub fn descendants(table: &[Vec<String>], id_: &str, include_self: bool) -> Res<Vec<String>> {
    descendants_body(table, id_, include_self)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_DESCENDANTS, &[&table, &id_, &Lit("値なし")]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn descendants_body(table: &[Vec<String>], id_: &str, include_self: bool) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    let mut v = Vec::new();
    if include_self {
        v.push(k);
    }
    v.extend(descend(&t, k));
    Ok(names(&t, &v))
}

/// tree.tree.ancestors: 祖先の id（近い親から根へ）
pub fn ancestors(table: &[Vec<String>], id_: &str) -> Res<Vec<String>> {
    ancestors_body(table, id_).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_ANCESTORS, &[&table, &id_]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn ancestors_body(table: &[Vec<String>], id_: &str) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    Ok(names(&t, &up(&t, k)))
}

/// tree.tree.path: 根から id までの表示名を区切りでつないだ文字列
pub fn path(table: &[Vec<String>], id_: &str, sep: &str) -> Res<String> {
    path_body(table, id_, sep).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_PATH, &[&table, &id_, &sep]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn path_body(table: &[Vec<String>], id_: &str, sep: &str) -> Res<String> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    let mut chain = vec![k];
    chain.extend(up(&t, k));
    chain.reverse();
    let labels: Vec<&str> = chain
        .iter()
        .map(|&i| {
            let r = t.row[i];
            if r.len() >= 3 && !r[2].is_empty() {
                r[2].as_str()
            } else {
                t.ids[i]
            }
        })
        .collect();
    Ok(labels.join(sep))
}

/// tree.tree.depth: 深さ（根が base）
pub fn depth(table: &[Vec<String>], id_: &str, base: i64) -> Res<i64> {
    depth_body(table, id_, base)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_DEPTH, &[&table, &id_, &base]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn depth_body(table: &[Vec<String>], id_: &str, base: i64) -> Res<i64> {
    let t = tree_of(table)?;
    let b = need01(base)?;
    let k = need(&t, id_)?;
    Ok(up(&t, k).len() as i64 + b)
}

/// tree.tree.is_leaf: 子が無いか
pub fn is_leaf(table: &[Vec<String>], id_: &str) -> Res<bool> {
    is_leaf_body(table, id_).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_IS_LEAF, &[&table, &id_]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_leaf_body(table: &[Vec<String>], id_: &str) -> Res<bool> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    Ok(t.kids[k].is_empty())
}

/// tree.tree.leaves: 葉の id（深さ優先）
pub fn leaves(table: &[Vec<String>]) -> Res<Vec<String>> {
    leaves_body(table).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_LEAVES, &[&table]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn leaves_body(table: &[Vec<String>]) -> Res<Vec<String>> {
    let t = tree_of(table)?;
    let order = preorder(&t, 0, false)?;
    Ok(order.iter().filter(|v| t.kids[v.0].is_empty()).map(|v| t.ids[v.0].to_string()).collect())
}

/// tree.tree.subtree_size: 自分を含めた部分木の大きさ
pub fn subtree_size(table: &[Vec<String>], id_: &str) -> Res<i64> {
    subtree_size_body(table, id_)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_SUBTREE_SIZE, &[&table, &id_]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn subtree_size_body(table: &[Vec<String>], id_: &str) -> Res<i64> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    Ok(1 + descend(&t, k).len() as i64)
}

/// tree.tree.is_descendant: id が ancestor の真の子孫か
pub fn is_descendant(table: &[Vec<String>], id_: &str, ancestor: &str) -> Res<bool> {
    is_descendant_body(table, id_, ancestor)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_IS_DESCENDANT, &[&table, &id_, &ancestor]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn is_descendant_body(table: &[Vec<String>], id_: &str, ancestor: &str) -> Res<bool> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    let a = need(&t, ancestor)?;
    Ok(up(&t, k).contains(&a))
}

/// tree.tree.lowest_common_ancestor: 共通の祖先のうち最も近いもの（無ければ None）
pub fn lowest_common_ancestor(table: &[Vec<String>], a: &str, b: &str) -> Res<Option<String>> {
    lowest_common_ancestor_body(table, a, b)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_LOWEST_COMMON_ANCESTOR, &[&table, &a, &b]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn lowest_common_ancestor_body(table: &[Vec<String>], a: &str, b: &str) -> Res<Option<String>> {
    let t = tree_of(table)?;
    let ia = need(&t, a)?;
    let ib = need(&t, b)?;
    let mut sa = vec![false; t.ids.len()];
    sa[ia] = true;
    for x in up(&t, ia) {
        sa[x] = true;
    }
    let mut chain = vec![ib];
    chain.extend(up(&t, ib));
    Ok(chain.into_iter().find(|&k| sa[k]).map(|k| t.ids[k].to_string()))
}

/// tree.tree.would_cycle: id を new_parent の下へ動かすと循環するか（空なら根へ）
pub fn would_cycle(table: &[Vec<String>], id_: &str, new_parent: &str) -> Res<bool> {
    would_cycle_body(table, id_, new_parent)
        .map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_WOULD_CYCLE, &[&table, &id_, &new_parent]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn would_cycle_body(table: &[Vec<String>], id_: &str, new_parent: &str) -> Res<bool> {
    let t = tree_of(table)?;
    let k = need(&t, id_)?;
    if new_parent.is_empty() {
        return Ok(false);
    }
    let p = need(&t, new_parent)?;
    Ok(p == k || up(&t, p).contains(&k))
}

/// tree.tree.dfs_order: 深さ優先の並び（番号|id|深さ）
pub fn dfs_order(table: &[Vec<String>], sort: i64) -> Res<Vec<Vec<String>>> {
    dfs_order_body(table, sort).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_DFS_ORDER, &[&table, &sort]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn dfs_order_body(table: &[Vec<String>], sort: i64) -> Res<Vec<Vec<String>>> {
    let t = tree_of(table)?;
    let s = need01(sort)?;
    let order = preorder(&t, s, true)?;
    Ok(order
        .into_iter()
        .map(|(k, dep, num)| vec![num.unwrap_or_default(), t.ids[k].to_string(), dep.to_string()])
        .collect())
}

/// tree.tree.rollup: 値の積み上げ（id|自分の値|子孫を含めた集計）。agg は 0 合計・1 件数・2 最大・3 最小
pub fn rollup(table: &[Vec<String>], agg: i64) -> Res<Vec<Vec<String>>> {
    rollup_body(table, agg).map_err(|e| e.look(crate::tree::error_codes::LOOK_TREE_ROLLUP, &[&table, &agg]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn rollup_body(table: &[Vec<String>], agg: i64) -> Res<Vec<Vec<String>>> {
    need_rows(table.len(), N_MAX)?;
    if !(0..=3).contains(&agg) {
        return Err(invalid("集計は 0〜3 です").with_code(com::BAD_ENUM));
    }
    let t = load(table, false)?;
    let n = t.ids.len();
    let mut ps: Vec<(usize, i64, usize)> = Vec::new();
    for (i, r) in t.row.iter().enumerate() {
        if r.len() >= 3 && !r[2].is_empty() {
            let (m, sc) = parse_dec(&r[2])?;
            ps.push((i, m, sc));
        }
    }
    let s = ps.iter().map(|p| p.2).max().unwrap_or(0);
    let mut vals: Vec<Option<i64>> = vec![None; n];
    for &(i, m, sc) in &ps {
        vals[i] = Some(rescale(m, sc, s)?);
    }
    let order = preorder(&t, 0, false)?;
    let mut cnt: Vec<i64> = vals.iter().map(|v| i64::from(v.is_some())).collect();
    let mut tot: Vec<i128> = vals.iter().map(|v| v.unwrap_or(0) as i128).collect();
    let mut mx = vals.clone();
    let mut mn = vals.clone();
    for &(k, _, _) in order.iter().rev() {
        let p = match t.par[k] {
            None => continue,
            Some(p) => p,
        };
        cnt[p] += cnt[k];
        tot[p] += tot[k];
        if let Some(x) = mx[k] {
            if mx[p].map_or(true, |y| x > y) {
                mx[p] = Some(x);
            }
        }
        if let Some(x) = mn[k] {
            if mn[p].map_or(true, |y| x < y) {
                mn[p] = Some(x);
            }
        }
    }
    let mut out = Vec::with_capacity(n);
    for &(k, _, _) in &order {
        let own = vals[k].map_or(String::new(), |v| fmt_dec(v, s));
        let tv = match agg {
            0 => fmt_dec(ck128(tot[k])?, s),
            1 => cnt[k].to_string(),
            2 => mx[k].map_or(String::new(), |v| fmt_dec(v, s)),
            _ => mn[k].map_or(String::new(), |v| fmt_dec(v, s)),
        };
        out.push(vec![t.ids[k].to_string(), own, tv]);
    }
    Ok(out)
}
