//! 拡充の新しいモジュールの正解表（tests/vectors/<モジュール>_*.tsv。見出しは fn・a〜h・expected）を、
//! 実行役の関数の表（runner/m_*.rs。テストの先頭で `#[path]` で取り込む）で全件照合する部品。
//! 値は実行役の書き方のまま（docs/runner-protocol.md）。引数の読み取りと答えの書き出しも実行役と同じ部品を通る。
//! 呼び出し側のファイルに `mod proto;`（runner/proto.rs）と、使う `m_*.rs` の取り込みが要る。
#![allow(dead_code)]

use crate::proto::{parse_value, Entry, Val, E, NULL};
use std::collections::BTreeMap;
use std::fs;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::PathBuf;

fn dir() -> PathBuf {
    match std::env::var("HIKARIKIT_VECTORS") {
        Ok(d) if !d.is_empty() => PathBuf::from(d),
        _ => PathBuf::from("../tests/vectors"),
    }
}

/// 正解表の 1 行
pub struct Row {
    pub fn_id: String,
    pub args: Vec<String>,
    pub expected: String,
}

/// 正解表を読む（コメントの行・空行を除く。見出しの a〜h の列を左から使う）
pub fn read_rows(name: &str) -> Vec<Row> {
    let path = dir().join(name);
    let text = fs::read_to_string(&path).unwrap_or_else(|e| panic!("{} を読めません: {}", path.display(), e));
    let mut header: Option<Vec<String>> = None;
    let mut out = Vec::new();
    for line in text.split('\n') {
        let line = line.trim_end_matches('\r');
        if line.starts_with('#') || (line.is_empty() && header.is_some()) {
            continue;
        }
        let cols: Vec<&str> = line.split('\t').collect();
        let h = match &header {
            None => {
                header = Some(cols.iter().map(|s| s.to_string()).collect());
                continue;
            }
            Some(h) => h,
        };
        let get = |n: &str| -> String {
            h.iter()
                .position(|x| x == n)
                .and_then(|i| cols.get(i))
                .map(|s| s.to_string())
                .unwrap_or_default()
        };
        let args = "abcdefgh"
            .chars()
            .filter(|c| h.iter().any(|x| x == &c.to_string()))
            .map(|c| get(&c.to_string()))
            .collect();
        out.push(Row {
            fn_id: get("fn"),
            args,
            expected: get("expected"),
        });
    }
    out
}

/// 実行役と同じ手順で 1 回呼び、答え（`OK` の値か、エラーの書き方 `!RANGE` など）を返す
pub fn call(entry: &Entry, raw_args: &[String]) -> String {
    let types: Vec<&str> = entry.types.split_whitespace().collect();
    let mut args = Vec::new();
    for (i, t) in types.iter().enumerate() {
        let optional = t.ends_with('?');
        let t = t.trim_end_matches('?');
        let raw = raw_args.get(i).map(|s| s.as_str()).unwrap_or("");
        if raw == NULL && optional {
            args.push(Val::Null);
            continue;
        }
        match parse_value(t, raw) {
            Ok(v) => args.push(v),
            Err(E::Proto(_)) => return "!PROTOCOL".to_string(),
            Err(E::Err(code, _)) => return code,
        }
    }
    for (t, a) in types.iter().zip(args.iter()) {
        if t.trim_end_matches('?') == "long" && a.opt_int() == Some(i64::MIN) {
            return "!INVALID".to_string();
        }
    }
    let f = entry.f;
    match catch_unwind(AssertUnwindSafe(|| f(&args))) {
        Ok(Ok(v)) => v,
        Ok(Err(E::Proto(_))) => "!PROTOCOL".to_string(),
        Ok(Err(E::Err(code, _))) => code,
        Err(_) => "!INTERNAL".to_string(),
    }
}

/// `entries` の全関数を、正解表 `tables` の行で全件照合する。どの関数にも 1 行以上あること、
/// 正解表に entries に無い関数の行が無いことも確かめる。照合した行の数を返す。
pub fn check_tables(entries: Vec<Entry>, tables: &[&str]) -> usize {
    std::panic::set_hook(Box::new(|_| {}));
    let by_id: BTreeMap<&str, &Entry> = entries.iter().map(|e| (e.id, e)).collect();
    let mut rows = Vec::new();
    for t in tables {
        rows.extend(read_rows(t));
    }
    let mut seen: BTreeMap<String, usize> = BTreeMap::new();
    let mut ng = Vec::new();
    for r in &rows {
        *seen.entry(r.fn_id.clone()).or_insert(0) += 1;
        match by_id.get(r.fn_id.as_str()) {
            None => ng.push(format!("正解表にあるのに照合していない関数: {}", r.fn_id)),
            Some(e) => {
                let got = call(e, &r.args);
                if got != r.expected {
                    ng.push(format!(
                        "{} {:?}\n  期待=[{}]\n  結果=[{}]",
                        r.fn_id, r.args, r.expected, got
                    ));
                }
            }
        }
    }
    for id in by_id.keys() {
        if !seen.contains_key(*id) {
            ng.push(format!("正解表に行がありません: {}", id));
        }
    }
    if !ng.is_empty() {
        let n = ng.len();
        ng.truncate(10);
        panic!("{} 件の不一致（{} 件中）\n{}", n, rows.len(), ng.join("\n"));
    }
    rows.len()
}
