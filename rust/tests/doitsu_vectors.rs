//! 同一判定モジュールを、全言語共通の正解表（tests/vectors/doitsu_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::doitsu::{self, DoitsuError};

fn run(r: Result<String, DoitsuError>) -> String {
    r.unwrap_or_else(|_| "!INVALID".to_string())
}

/// 「\」で始まる 2 文字を 1 つとして区切る
fn split_esc(s: &str, sep: char) -> Vec<String> {
    let cs: Vec<char> = s.chars().collect();
    let (mut parts, mut cur, mut i) = (Vec::new(), String::new(), 0);
    while i < cs.len() {
        if cs[i] == '\\' && i + 1 < cs.len() {
            cur.push(cs[i]);
            cur.push(cs[i + 1]);
            i += 2;
        } else if cs[i] == sep {
            parts.push(std::mem::take(&mut cur));
            i += 1;
        } else {
            cur.push(cs[i]);
            i += 1;
        }
    }
    parts.push(cur);
    parts
}

fn unesc(s: &str) -> String {
    let cs: Vec<char> = s.chars().collect();
    let (mut out, mut i) = (String::new(), 0);
    while i < cs.len() {
        if cs[i] == '\\' && i + 1 < cs.len() {
            out.push(cs[i + 1]);
            i += 2;
        } else {
            out.push(cs[i]);
            i += 1;
        }
    }
    out
}

fn parse_table(s: &str) -> Vec<Vec<String>> {
    if s.is_empty() {
        return Vec::new();
    }
    split_esc(s, ';')
        .iter()
        .map(|r| split_esc(r, '|').iter().map(|c| unesc(c)).collect())
        .collect()
}

fn parse_list(s: &str) -> Vec<String> {
    split_esc(s, '|').iter().map(|c| unesc(c)).collect()
}

fn fmt(rows: Vec<Vec<String>>) -> String {
    rows.iter().map(|r| r.join("|")).collect::<Vec<_>>().join(";")
}

#[test]
fn 点数() {
    let mut ng = Ng::new();
    let rows = read_tsv("doitsu_score_pair.tsv");
    for (n, r) in rows.iter().enumerate() {
        let got = run(doitsu::score_pair(&parse_list(&r[0]), &parse_list(&r[1]), &r[2]).map(|p| p.to_text()));
        ng.check(&r[3], &got, &format!("score.pair #{} spec={}", n, r[2]));
    }
    println!("doitsu_score_pair.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 束ね() {
    let mut ng = Ng::new();
    let rows = read_tsv("doitsu_cluster_group.tsv");
    for (n, r) in rows.iter().enumerate() {
        let got = run(doitsu::cluster_group(&parse_table(&r[0]), &r[1])
            .map(|x| fmt(x.iter().map(|g| g.to_list()).collect())));
        ng.check(&r[2], &got, &format!("cluster.group #{} spec={}", n, r[1]));
    }
    println!("doitsu_cluster_group.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 組の一覧() {
    let mut ng = Ng::new();
    let rows = read_tsv("doitsu_cluster_pairs.tsv");
    for (n, r) in rows.iter().enumerate() {
        let got = run(doitsu::cluster_pairs(&parse_table(&r[0]), &r[1])
            .map(|x| fmt(x.iter().map(|g| g.to_list()).collect())));
        ng.check(&r[2], &got, &format!("cluster.pairs #{} spec={}", n, r[1]));
    }
    println!("doitsu_cluster_pairs.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}
