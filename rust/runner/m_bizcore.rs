#![allow(dead_code)]
//! 拡充の新しいモジュールの実行役に共通の部品（hikarikit::bizcore のエラーの書き方・引数の読み出し）。
//! 関数の表は持たない（bizcore は内部のモジュール）。

use crate::proto::{Val, E};
use hikarikit::bizcore::{Error, Kind};

impl From<Error> for E {
    fn from(e: Error) -> E {
        match e.kind() {
            Kind::Protocol => E::Proto(e.message().to_string()),
            _ => E::Err(e.code(), e.message().to_string()),
        }
    }
}

/// 一覧の引数（`list:long`）→ i64 の並び
pub fn longs(v: &Val) -> Vec<i64> {
    v.list().iter().map(|x| x.int()).collect()
}

/// 一覧の引数（`list:string`）→ 文字列の並び
pub fn strs(v: &Val) -> Vec<String> {
    v.list()
        .iter()
        .map(|x| match x {
            Val::Str(s) => s.clone(),
            _ => String::new(),
        })
        .collect()
}

/// `int` 型の引数（32 ビット）
pub fn i(v: &Val) -> i64 {
    v.int()
}

fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

/// 通日（0001-01-01 = 1）→ `YYYY-MM-DD`。日付のモジュールに依存しない計算（範囲の外の通日は呼ぶ側が先に除く）
pub fn fmt_ord(n: i64) -> String {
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
    loop {
        let dim = match m {
            2 => {
                if is_leap(y) {
                    29
                } else {
                    28
                }
            }
            4 | 6 | 9 | 11 => 30,
            _ => 31,
        };
        if r < dim || m == 12 {
            break;
        }
        r -= dim;
        m += 1;
    }
    format!("{:04}-{:02}-{:02}", y, m, r + 1)
}
