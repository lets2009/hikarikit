//! 締め・支払い・契約の期間（dates_terms）: 締めと支払いの書き方・月度・支払日・手形のサイト・契約期間・更新・日割り・繰り返しの予定。
//!
//! 日付は通日（0001-01-01 = 1。[`crate::dates_calc::base`]）で計算し、公開の関数の入口と出口だけ [`Date`] と変換する。
//! 依存は bizcore・dates_calc・dates_calendar（会社のカレンダーの内部の部品）。関数 id `dates.terms.parse` → [`parse`]。
//! 設計書 docs/dates-terms-design.md・説明書 docs/dates-terms.md。手本は Python 版 python/hikarikit/dates_terms/。

pub mod error_codes;
mod contract;
mod prorate;
mod recur;
mod terms;

pub use contract::*;
pub use prorate::*;
pub use recur::*;
pub use terms::*;

use crate::dates_terms::error_codes as ec;
use crate::com_error_codes as com;
use crate::bizcore::{fullwidth_ascii_to_half, invalid, parse_err, Error, Res};
use crate::dates::Date;
use crate::dates_calc::base as dc;
use crate::dates_calc::DateError;
use crate::dates_calendar::{CalendarError, Cal};

const LIST_LIMIT: i64 = 3700; // 一覧の要素の上限
const MONTH_LIMIT: i64 = 1200; // 月の一覧の上限（100 年）
const RENEW_LIMIT: i64 = 10000; // 更新の回数の上限
const TERM_MONTHS_MAX: i64 = 12000; // 期間の上限（1,000 年）
const TERM_DAYS_MAX: i64 = 3_660_000; // 期間の上限（日）
const SITE_DAYS_MAX: i64 = 3650;
const SITE_MONTHS_MAX: i64 = 120;
const KA_CHARS: &str = "かヶケカヵ箇";
const AMOUNT_MAX_PRORA: i64 = 1_000_000_000_000;

/// 日付の部品・カレンダーのエラーを、種類と場所を変えずに bizcore のエラーにする
pub(crate) trait Bz<T> {
    fn bz(self) -> Res<T>;
}

impl<T> Bz<T> for Result<T, DateError> {
    fn bz(self) -> Res<T> {
        self.map_err(|e| Error::from_kind_name(e.kind().name(), e.message(), None))
    }
}

impl<T> Bz<T> for Result<T, CalendarError> {
    fn bz(self) -> Res<T> {
        self.map_err(|e| Error::from_kind_name(e.kind().name(), e.message(), e.location()))
    }
}

/// 全角英数を半角にして、空白（全角も）を全部取る。書き方（締めと支払い・期間・サイト）を読む前の整形
fn squash(text: &str) -> Vec<char> {
    fullwidth_ascii_to_half(text)
        .chars()
        .filter(|c| !matches!(c, ' ' | '\t' | '\r' | '\n'))
        .collect()
}

/// s の i から w が始まるか（Python の str.startswith(w, i)）
fn has_at(s: &[char], i: usize, w: &str) -> bool {
    let wr: Vec<char> = w.chars().collect();
    i + wr.len() <= s.len() && s[i..i + wr.len()] == wr[..]
}

/// s の i から ASCII の数字を読む → (値, 次の位置)。数字が無い・maxlen 桁を超えるときは !PARSE
fn digits_at(s: &[char], i: usize, maxlen: usize) -> Res<(i64, usize)> {
    let mut j = i;
    while j < s.len() && s[j].is_ascii_digit() {
        j += 1;
    }
    if j == i || j - i > maxlen {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    Ok((s[i..j].iter().fold(0i64, |n, c| n * 10 + (*c as u8 - b'0') as i64), j))
}

/// y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日
fn close_of(y: i64, m: i64, c: i64) -> i64 {
    let dm = dc::dim(y, m);
    if c == 0 || c >= dm {
        dc::to_ord(y, m, dm)
    } else {
        dc::to_ord(y, m, c)
    }
}

fn ym_add(y: i64, m: i64, k: i64) -> Res<(i64, i64)> {
    dc::ym_add(y, m, k).bz()
}

fn chk(n: i64) -> Res<i64> {
    dc::chk(n).bz()
}

/// n 日を含む締めの期間の締め日（通日）
fn closing_ord(n: i64, c: i64) -> Res<i64> {
    let (y, m, _) = dc::from_ord(n);
    let e = close_of(y, m, c);
    if n <= e {
        return Ok(e);
    }
    let (y2, m2) = ym_add(y, m, 1)?;
    Ok(close_of(y2, m2, c))
}

/// 列挙の番号の確かめ（範囲の検査より先に行う。boundary-rules §4）
fn need_enum(value: i64, allowed: &[i64]) -> Res<()> {
    if allowed.contains(&value) {
        return Ok(());
    }
    Err(invalid("番号が不正です").with_code(com::BAD_ENUM))
}

/// 休みの日の寄せ方（dates.calendar.adjust と同じ。定義は読み込み済み）。0 そのまま・1 翌営業日・2 前営業日・
/// 3 翌営業日（月をまたぐなら前営業日）・4 前営業日（月をまたぐなら翌営業日）
fn adjust_day(cal: &Cal, n: i64, mode: i64) -> Res<i64> {
    if mode == 0 || cal.is_bd(n).bz()? {
        return Ok(n);
    }
    if mode == 1 {
        return cal.step(n, 1).bz();
    }
    if mode == 2 {
        return cal.step(n, -1).bz();
    }
    let (y, m, _) = dc::from_ord(n);
    let same = |x: i64| {
        let (a, b, _) = dc::from_ord(x);
        a == y && b == m
    };
    if mode == 3 {
        let f = cal.step(n, 1).bz()?;
        if same(f) {
            return Ok(f);
        }
        return cal.step(n, -1).bz();
    }
    let p = cal.step(n, -1).bz()?;
    if same(p) {
        return Ok(p);
    }
    cal.step(n, 1).bz()
}

fn parse_calendar(text: &str) -> Res<std::rc::Rc<Cal>> {
    crate::dates_calendar::parse_calendar(text).bz()
}

fn date_of(n: i64) -> Res<Date> {
    dc::date_of(n).bz()
}

fn ord_of(d: Date) -> i64 {
    dc::ord_of(d)
}
