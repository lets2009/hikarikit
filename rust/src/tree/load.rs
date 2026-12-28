//! 親子の表の読み込み（tree と hiercode が使う内部の部品）。再帰を使わない。
//! 手本は Python 版 `tree/_load.py`。id は出てきた順の番号（添字）で持つ。

use crate::tree::error_codes as ec;
use crate::bizcore::{invalid, Res};
use std::collections::HashMap;

/// 読み込んだ親子の表。`ids` は出てきた順の id（重複は最初の行だけ）。以降の添字はすべて `ids` の番号。
pub struct Loaded<'a> {
    /// 出てきた順の id
    pub ids: Vec<&'a str>,
    /// id → 番号
    pub index: HashMap<&'a str, usize>,
    /// 番号ごとの行（最初の行）
    pub row: Vec<&'a [String]>,
    /// 番号ごとの出てきた回数（重複が無ければ 1）
    pub dups: Vec<usize>,
    /// 番号ごとの元の親の欄
    pub rawpar: Vec<&'a str>,
    /// 番号ごとの親（根なら None）
    pub par: Vec<Option<usize>>,
    /// 親が表に無い行の番号（出てきた順）
    pub orphans: Vec<usize>,
    /// 循環に含まれるか
    pub cyc: Vec<bool>,
    /// 番号ごとの子（表の順）
    pub kids: Vec<Vec<usize>>,
    /// 根（表の順）
    pub roots: Vec<usize>,
}

/// 親子の表 `子|親|…` を読む。tolerant なら重複・循環があっても読む（診断用）。tolerant でなくて重複・循環があれば !INVALID。
pub fn load(rows: &[Vec<String>], tolerant: bool) -> Res<Loaded<'_>> {
    for r in rows {
        if r.len() < 2 || r[0].is_empty() {
            return Err(invalid("行の形が不正です（子|親|…）").with_code(ec::BAD_ROW));
        }
    }
    let mut ids: Vec<&str> = Vec::new();
    let mut index: HashMap<&str, usize> = HashMap::new();
    let mut row: Vec<&[String]> = Vec::new();
    let mut dups: Vec<usize> = Vec::new();
    let mut rawpar: Vec<&str> = Vec::new();
    for r in rows {
        let k = r[0].as_str();
        if let Some(&i) = index.get(k) {
            dups[i] += 1;
            continue;
        }
        index.insert(k, ids.len());
        ids.push(k);
        row.push(r.as_slice());
        dups.push(1);
        rawpar.push(r[1].as_str());
    }
    let n = ids.len();
    let mut par: Vec<Option<usize>> = vec![None; n];
    let mut orphans = Vec::new();
    for i in 0..n {
        let p = rawpar[i];
        if p.is_empty() {
            continue;
        }
        match index.get(p) {
            Some(&j) => par[i] = Some(j),
            None => orphans.push(i),
        }
    }
    let cyc = cycle_set(&par);
    if !tolerant && (dups.iter().any(|&c| c > 1) || cyc.iter().any(|&c| c)) {
        return Err(invalid("id の重複か循環があります").with_code(ec::DUP_OR_CYCLE));
    }
    let mut kids: Vec<Vec<usize>> = vec![Vec::new(); n];
    let mut roots = Vec::new();
    for (i, p) in par.iter().enumerate() {
        match p {
            None => roots.push(i),
            Some(p) => kids[*p].push(i),
        }
    }
    Ok(Loaded { ids, index, row, dups, rawpar, par, orphans, cyc, kids, roots })
}

/// 親をたどる辺でできる循環に含まれる番号の印。
pub fn cycle_set(par: &[Option<usize>]) -> Vec<bool> {
    let n = par.len();
    let mut state = vec![0u8; n];
    let mut cyc = vec![false; n];
    for s in 0..n {
        if state[s] != 0 {
            continue;
        }
        let mut path: Vec<usize> = Vec::new();
        let mut u = Some(s);
        while let Some(x) = u {
            if state[x] != 0 {
                break;
            }
            state[x] = 1;
            path.push(x);
            u = par[x];
        }
        if let Some(x) = u {
            if state[x] == 1 {
                // state が 1 の x は path の中にある
                let j = path.iter().position(|&v| v == x).unwrap_or(0);
                for &v in &path[j..] {
                    cyc[v] = true;
                }
            }
        }
        for v in path {
            state[v] = 2;
        }
    }
    cyc
}
