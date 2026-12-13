//! 正解表（tests/vectors）の読み込み。場所は環境変数 HIKARIKIT_VECTORS、無ければ ../tests/vectors。
#![allow(dead_code)]

use std::fs;
use std::path::PathBuf;

fn dir() -> PathBuf {
    match std::env::var("HIKARIKIT_VECTORS") {
        Ok(d) if !d.is_empty() => PathBuf::from(d),
        _ => PathBuf::from("../tests/vectors"),
    }
}

fn read_raw(name: &str) -> Vec<String> {
    let path = dir().join(name);
    let text = fs::read_to_string(&path).unwrap_or_else(|e| panic!("{} を読めません: {}", path.display(), e));
    text.lines().map(String::from).collect()
}

/// 見出しとコメントを除いた行。各行は列（末尾の空の列も残す）。`sep` は ',' か '\t'。
/// CSV は空行も読み飛ばす（TSV は読み飛ばさない）。
pub fn read(name: &str, sep: char) -> Vec<Vec<String>> {
    let mut rows = Vec::new();
    let mut header = true;
    for line in read_raw(name) {
        if line.starts_with('#') || (sep == ',' && line.is_empty()) {
            continue;
        }
        if header {
            header = false;
            continue;
        }
        rows.push(line.split(sep).map(String::from).collect());
    }
    rows
}

pub fn read_csv(name: &str) -> Vec<Vec<String>> {
    read(name, ',')
}

pub fn read_tsv(name: &str) -> Vec<Vec<String>> {
    read(name, '\t')
}

/// 食い違いを集めて、あれば全部出して失敗する
pub struct Ng(Vec<String>);

impl Ng {
    pub fn new() -> Ng {
        Ng(Vec::new())
    }

    pub fn check(&mut self, expect: &str, got: &str, label: &str) {
        if expect != got {
            self.0
                .push(format!("{}\n  期待=[{}]\n  結果=[{}]", label, expect, got));
        }
    }

    pub fn push(&mut self, msg: String) {
        self.0.push(msg);
    }

    pub fn finish(self) {
        let n = self.0.len();
        assert!(
            n == 0,
            "{} 件の食い違い\n{}",
            n,
            self.0.iter().take(30).cloned().collect::<Vec<_>>().join("\n")
        );
    }
}
