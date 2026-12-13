//! 突合モジュールを、全言語共通の正解表（tests/vectors/tsugo_*.tsv）で照合する。

mod common;

use common::{read_tsv, Ng};
use hikarikit::tsugo::{self, MatchRow, TsugoError};

fn run(r: Result<String, TsugoError>) -> String {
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

fn fmt(rows: &[MatchRow]) -> String {
    rows.iter().map(|r| r.to_list().join("|")).collect::<Vec<_>>().join(";")
}

#[test]
fn 突合() {
    let mut ng = Ng::new();
    let rows = read_tsv("tsugo_reconcile.tsv");
    for (n, r) in rows.iter().enumerate() {
        let got = run(tsugo::reconcile(&parse_table(&r[0]), &parse_table(&r[1]), &r[2]).map(|x| fmt(&x)));
        ng.check(&r[3], &got, &format!("reconcile #{} spec={}", n, r[2]));
    }
    println!("tsugo_reconcile.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 件数() {
    let mut ng = Ng::new();
    let rows = read_tsv("tsugo_summary.tsv");
    for r in &rows {
        let list: Vec<MatchRow> = parse_table(&r[0]).iter().map(|x| MatchRow::new(&x[0], 0, 0, "")).collect();
        ng.check(&r[1], &run(tsugo::summary(&list)), &format!("summary [{}]", r[0]));
    }
    println!("tsugo_summary.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 合算() {
    let mut ng = Ng::new();
    let rows = read_tsv("tsugo_find.tsv");
    for r in &rows {
        let amounts: Vec<i64> = if r[0].is_empty() { Vec::new() } else { r[0].split('|').map(|x| x.parse().unwrap()).collect() };
        let got = run(tsugo::find(&amounts, r[1].parse().unwrap(), &r[2]).map(|v| {
            v.iter().map(|i| i.to_string()).collect::<Vec<_>>().join("|")
        }));
        ng.check(&r[3], &got, &format!("find {} -> {} spec={}", r[0], r[1], r[2]));
    }
    println!("tsugo_find.tsv {} 件", rows.len());
    assert!(!rows.is_empty());
    ng.finish();
}

#[test]
fn 結果の行() {
    let l = vec![vec!["A".to_string(), "1".to_string()]];
    let r = vec![vec!["A".to_string(), "2".to_string()], vec!["B".to_string(), "1".to_string()]];
    let res = tsugo::reconcile(&l, &r, "key=1:1;cmp=2:2:amount:0").unwrap();
    assert_eq!(vec![MatchRow::new("DIFF", 1, 1, "1"), MatchRow::new("RIGHT", 0, 2, "")], res);
    assert_eq!(vec!["DIFF", "1", "1", "1"], res[0].to_list());
}
