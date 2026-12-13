#![allow(dead_code)]
//! 実行役の答えの書き出し（戻り値の型ごと）。`o` で始まる名前は「答えが無い（!NULL）かもしれない」版。

use crate::proto::{escape, format_table, NULL};

/// 通日（0001-01-01 = 1）→ `YYYY-MM-DD`（日付の部品を持たない組み立てでも使えるよう、ここで計算する）
fn fmt_ord(n: i64) -> String {
    fn dim(y: i64, m: i64) -> i64 {
        let leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
        match m {
            2 if leap => 29,
            2 => 28,
            4 | 6 | 9 | 11 => 30,
            _ => 31,
        }
    }
    let n0 = n - 1;
    let q400 = n0.div_euclid(146_097);
    let mut r = n0.rem_euclid(146_097);
    let q100 = (r / 36_524).min(3);
    r -= q100 * 36_524;
    let q4 = r / 1461;
    r -= q4 * 1461;
    let q1 = (r / 365).min(3);
    r -= q1 * 365;
    let y = q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1;
    let mut m = 1;
    while r >= dim(y, m) {
        r -= dim(y, m);
        m += 1;
    }
    format!("{:04}-{:02}-{:02}", y, m, r + 1)
}

/// string
pub fn s(r: String) -> String {
    escape(&r)
}
/// int・long
pub fn n(r: i64) -> String {
    r.to_string()
}
/// bool
pub fn b(r: bool) -> String {
    if r { "true" } else { "false" }.to_string()
}
/// date（通日）
pub fn d(r: i64) -> String {
    fmt_ord(r)
}
/// table
pub fn t(r: Vec<Vec<String>>) -> String {
    format_table(&r)
}
/// list:string
pub fn ls(r: Vec<String>) -> String {
    r.iter().map(|x| escape(x)).collect::<Vec<_>>().join("|")
}
/// list:int・list:long
pub fn ln(r: Vec<i64>) -> String {
    r.iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

fn opt<T>(r: Option<T>, f: fn(T) -> String) -> String {
    match r {
        Some(v) => f(v),
        None => NULL.to_string(),
    }
}
/// string（答えが無いときは !NULL）
pub fn os(r: Option<String>) -> String {
    opt(r, s)
}
/// int・long（同上）
pub fn on(r: Option<i64>) -> String {
    opt(r, n)
}
/// bool（同上）
pub fn ob(r: Option<bool>) -> String {
    opt(r, b)
}
/// date（同上）
pub fn od(r: Option<i64>) -> String {
    opt(r, d)
}
/// table（同上）
pub fn ot(r: Option<Vec<Vec<String>>>) -> String {
    opt(r, t)
}
/// list:string（同上）
pub fn ols(r: Option<Vec<String>>) -> String {
    opt(r, ls)
}
/// list:int・list:long（同上）
pub fn oln(r: Option<Vec<i64>>) -> String {
    opt(r, ln)
}
