//! 拡充の新しいモジュールの実行役に共通の日付の部品（dates_calc に依存するモジュールだけが使う）。
#![allow(dead_code)]

use crate::proto::{Val, E};
use hikarikit::dates::Date;
use hikarikit::dates_calc::base;

/// 日付の引数 → Date（形と暦は読み取りのときに確認済み）
pub fn date(v: &Val) -> Result<Date, E> {
    let (y, m, d) = v.ymd();
    Date::new(y, m, d).map_err(|e| E::invalid(e.message().to_string()))
}

/// 日付の引数 → 通日（0001-01-01 = 1）
pub fn ord(v: &Val) -> i64 {
    let (y, m, d) = v.ymd();
    base::to_ord(i64::from(y), i64::from(m), i64::from(d))
}

/// 一覧の引数（`list:date`）→ 通日の並び
pub fn ords(v: &Val) -> Vec<i64> {
    v.list().iter().map(ord).collect()
}
