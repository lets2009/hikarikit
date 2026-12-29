//! 繰り返しの予定（`dates.terms.recur_next`）。

use crate::com_error_detail::{Lit, Look};
use crate::dates_calendar::error_codes as ec_dates_calendar;
use crate::bizcore::error_codes as bec;
use crate::dates::error_codes as dec;
use crate::dates_terms::error_codes as ec;
use super::*;
use crate::bizcore::{invalid_w, parse_spec, range_msg, spec_int, IntOpt};
use std::collections::BTreeSet;

const REC_COMMON: [&str; 3] = ["type", "include", "adjust"];
const WD_NAMES: [&str; 7] = ["mon", "tue", "wed", "thu", "fri", "sat", "sun"];
const REC_BACK: i64 = 62; // 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか
const REC_BD_BUDGET: i64 = 300_000; // カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）

fn rec_keys(typ: &str) -> Option<&'static [&'static str]> {
    Some(match typ {
        "daily" => &["interval"],
        "weekly" => &["interval", "weekday"],
        "monthly_day" => &["interval", "day", "short"],
        "monthly_end" => &["interval"],
        "monthly_nth" => &["interval", "nth", "weekday"],
        "monthly_bd" => &["interval", "nth"],
        "yearly" => &["interval", "month", "day", "short"],
        _ => return None,
    })
}

fn rec_interval_max(typ: &str) -> i64 {
    match typ {
        "daily" => 3700,
        "weekly" => 520,
        "yearly" => 100,
        _ => 120,
    }
}

#[derive(Default)]
struct Rule {
    typ: String,
    interval: i64,
    include: i64,
    adjust: i64,
    short: String,
    weekdays: Vec<i64>, // weekly（1〜7 の昇順）
    weekday: i64,       // monthly_nth
    day: i64,
    nth: i64,
    month: i64,
}

fn wd_index(s: &str) -> Option<usize> {
    WD_NAMES.iter().position(|&w| w == s)
}

fn parse_rule(text: &str) -> Res<Rule> {
    let mut names: BTreeSet<&str> = REC_COMMON.iter().copied().collect();
    for t in ["daily", "weekly", "monthly_day", "monthly_end", "monthly_nth", "monthly_bd", "yearly"] {
        names.extend(rec_keys(t).unwrap_or(&[]).iter().copied());
    }
    let names: Vec<&str> = names.into_iter().collect();
    let spec = parse_spec(text, &names, &[])?;
    let typ = spec.get("type").unwrap_or("");
    let keys = match rec_keys(typ) {
        Some(k) => k,
        None => return Err(invalid_w("type", "不正な値です").with_code(ec::BAD_RULE)),
    };
    for k in spec.names() {
        if !REC_COMMON.contains(&k) && !keys.contains(&k) {
            return Err(invalid_w(k, "不正な値です").with_code(ec::SPEC_KEY_NOT_ALLOWED));
        }
    }
    let mut r = Rule { typ: typ.to_string(), ..Default::default() };
    r.interval = spec_int(&spec, "interval", IntOpt::new(1, rec_interval_max(typ), Some(1)))?;
    r.include = spec_int(&spec, "include", IntOpt::new(0, 1, Some(0)))?;
    r.adjust = spec_int(&spec, "adjust", IntOpt::new(0, 4, Some(0)))?;
    if keys.contains(&"short") {
        let sh = spec.get("short").unwrap_or("clip");
        if sh != "clip" && sh != "skip" {
            return Err(invalid_w("short", "不正な値です").with_code(ec::BAD_RULE));
        }
        r.short = sh.to_string();
    }
    match typ {
        "weekly" => {
            let w = spec.get("weekday").ok_or_else(|| invalid_w("weekday", "不正な値です").with_code(ec::BAD_RULE))?;
            let mut seen = BTreeSet::new();
            for t in w.split(',') {
                let i = wd_index(t).ok_or_else(|| invalid_w("weekday", "不正な値です").with_code(ec::BAD_RULE))?;
                seen.insert(i as i64 + 1);
            }
            r.weekdays = seen.into_iter().collect();
        }
        "monthly_day" => r.day = spec_int(&spec, "day", IntOpt::new(1, 31, None))?,
        "monthly_nth" => {
            let nth = spec_int(&spec, "nth", IntOpt::new(-5, 5, None))?;
            if nth == 0 {
                return Err(invalid_w("nth", "不正な値です").with_code(ec::BAD_RULE));
            }
            r.nth = nth;
            let i = spec.get("weekday").and_then(wd_index).ok_or_else(|| invalid_w("weekday", "不正な値です").with_code(ec::BAD_RULE))?;
            r.weekday = i as i64 + 1;
        }
        "monthly_bd" => {
            let nth = spec_int(&spec, "nth", IntOpt::new(-23, 23, None))?;
            if nth == 0 {
                return Err(invalid_w("nth", "不正な値です").with_code(ec::BAD_RULE));
            }
            r.nth = nth;
        }
        "yearly" => {
            r.month = spec_int(&spec, "month", IntOpt::new(1, 12, None))?;
            r.day = spec_int(&spec, "day", IntOpt::new(1, 31, None))?;
            if r.day > dc::dim(2000, r.month) {
                return Err(invalid_w("day", "不正な値です").with_code(ec::BAD_RULE));
            }
        }
        _ => {}
    }
    Ok(r)
}

/// カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本 tools/dates_terms_ref.py の _Budget と同じ順で数える）
struct Budget {
    cal: std::rc::Rc<Cal>,
    n: i64,
}

impl Budget {
    fn bd(&mut self, d: i64) -> Res<bool> {
        self.n += 1;
        if self.n > REC_BD_BUDGET {
            return Err(range_msg("カレンダーを調べる回数が多すぎます").with_code(ec::SEARCH_TOO_WIDE));
        }
        self.cal.is_bd(d).bz()
    }

    fn step(&mut self, d: i64, dir: i64) -> Res<i64> {
        let mut c = d;
        for _ in 0..dc::LIST_LIMIT {
            c += dir;
            if !(dc::MIN_ORD..=dc::MAX_ORD).contains(&c) {
                return Err(range_msg("範囲の外です").with_code(dec::DATE_OUT_OF_RANGE));
            }
            if self.bd(c)? {
                return Ok(c);
            }
        }
        Err(range_msg("範囲の外です").with_code(ec_dates_calendar::NO_BUSINESS_DAY_IN_LIMIT))
    }

    fn adjust(&mut self, d: i64, mode: i64) -> Res<i64> {
        if mode == 0 || self.bd(d)? {
            return Ok(d);
        }
        if mode == 1 {
            return self.step(d, 1);
        }
        if mode == 2 {
            return self.step(d, -1);
        }
        let (y, m, _) = dc::from_ord(d);
        let same = |x: i64| {
            let (a, c, _) = dc::from_ord(x);
            a == y && c == m
        };
        if mode == 3 {
            let f = self.step(d, 1)?;
            if same(f) {
                return Ok(f);
            }
            return self.step(d, -1);
        }
        let p = self.step(d, -1)?;
        if same(p) {
            return Ok(p);
        }
        self.step(d, 1)
    }

    /// y 年 m 月の第 k 営業日（k<0 は後ろから）。その月に無ければ None（Python では INVALID の日付エラー）
    fn nth_bd(&mut self, y: i64, m: i64, k: i64) -> Res<Option<i64>> {
        dc::need_month(m).bz()?;
        dc::need_year(y).bz()?;
        let first = dc::to_ord(y, m, 1);
        let dm = dc::dim(y, m);
        let want = k.abs();
        let mut c = 0;
        for i in 0..dm {
            let d = if k < 0 { first + dm - 1 - i } else { first + i };
            if self.bd(d)? {
                c += 1;
                if c == want {
                    return Ok(Some(d));
                }
            }
        }
        Ok(None)
    }
}

/// anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に f へ渡す。9999-12-31 を超えたら終わり。f が false を返したら止める
fn candidates(r: &Rule, anchor: i64, lo: i64, b: &mut Budget, f: &mut dyn FnMut(i64, &mut Budget) -> Res<bool>) -> Res<()> {
    let (typ, itv) = (r.typ.as_str(), r.interval);
    match typ {
        "daily" => {
            let mut k = 0.max(-(anchor - lo).div_euclid(itv));
            loop {
                let c = anchor + k * itv;
                if c > dc::MAX_ORD {
                    return Ok(());
                }
                if !f(c, b)? {
                    return Ok(());
                }
                k += 1;
            }
        }
        "weekly" => {
            let w0 = anchor - (dc::iso_wd(anchor) - 1);
            let stp = 7 * itv;
            let mut k = 0.max((lo - w0).div_euclid(stp));
            loop {
                let base = w0 + k * stp;
                if base > dc::MAX_ORD {
                    return Ok(());
                }
                for &wd in &r.weekdays {
                    let c = base + wd - 1;
                    if c >= anchor && c >= lo {
                        if c > dc::MAX_ORD {
                            return Ok(());
                        }
                        if !f(c, b)? {
                            return Ok(());
                        }
                    }
                }
                k += 1;
            }
        }
        _ => {}
    }
    let (ay, am, _) = dc::from_ord(anchor);
    if typ == "yearly" {
        let (ly, _, _) = dc::from_ord(lo);
        let mut k = 0.max((ly - ay).div_euclid(itv));
        loop {
            let y = ay + k * itv;
            if y > 9999 {
                return Ok(());
            }
            let (mo, d) = (r.month, r.day);
            let mut c = -1;
            if d <= dc::dim(y, mo) {
                c = dc::to_ord(y, mo, d);
            } else if r.short == "clip" {
                c = dc::to_ord(y, mo, dc::dim(y, mo));
            }
            if c >= 0 && c >= anchor && c >= lo && !f(c, b)? {
                return Ok(());
            }
            k += 1;
        }
    }
    let idx0 = ay * 12 + am - 1;
    let (ly, lm, _) = dc::from_ord(lo);
    let mut k = 0.max((ly * 12 + lm - 1 - idx0).div_euclid(itv));
    loop {
        let y = (idx0 + k * itv).div_euclid(12);
        let m = (idx0 + k * itv).rem_euclid(12) + 1;
        if y > 9999 {
            return Ok(());
        }
        let dm = dc::dim(y, m);
        let mut c = -1;
        match typ {
            "monthly_day" => {
                if r.day <= dm {
                    c = dc::to_ord(y, m, r.day);
                } else if r.short == "clip" {
                    c = dc::to_ord(y, m, dm);
                }
            }
            "monthly_end" => c = dc::to_ord(y, m, dm),
            "monthly_nth" => {
                let (nth, wd) = (r.nth, r.weekday);
                let day = if nth > 0 {
                    let first = dc::to_ord(y, m, 1);
                    1 + (wd - dc::iso_wd(first)).rem_euclid(7) + (nth - 1) * 7
                } else {
                    let last = dc::to_ord(y, m, dm);
                    dm - (dc::iso_wd(last) - wd).rem_euclid(7) - (-nth - 1) * 7
                };
                if day >= 1 && day <= dm {
                    c = dc::to_ord(y, m, day);
                }
            }
            _ => {
                // monthly_bd
                if let Some(d) = b.nth_bd(y, m, r.nth)? {
                    c = d;
                }
            }
        }
        if c >= 0 && c >= anchor && c >= lo && !f(c, b)? {
            return Ok(());
        }
        k += 1;
    }
}

/// 規則 rule（type=monthly_nth;nth=2;weekday=tue など）の予定を、起点 anchor から数えて from より後（include=1 ならその日も）の
/// n 件（1〜3700）返す。休みの日の寄せ方は規則の adjust。9999-12-31 までに n 件なければ !RANGE
pub fn recur_next(rule_text: &str, anchor: Date, from: Date, n: i64, calendar: &str) -> Res<Vec<Date>> {
    recur_next_body(rule_text, anchor, from, n, calendar)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_RECUR_NEXT, &[&rule_text, &Lit("日付"), &Lit("日付"), &n, &calendar]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn recur_next_body(rule_text: &str, anchor: Date, from: Date, n: i64, calendar: &str) -> Res<Vec<Date>> {
    let rl = parse_rule(rule_text)?;
    if n < 1 {
        return Err(invalid("個数は 1 以上です").with_code(ec::BAD_COUNT));
    }
    if n > LIST_LIMIT {
        return Err(range_msg("個数は 3700 までです").with_code(bec::TOO_MANY_ITEMS));
    }
    let mut b = Budget { cal: parse_calendar(calendar)?, n: 0 };
    let (a, fr) = (ord_of(anchor), ord_of(from));
    let inc = if rl.include != 0 { 0 } else { 1 };
    let lo = a.max(fr + inc);
    let raw_lo = a.max(lo - REC_BACK);
    let mut out: Vec<Date> = Vec::new();
    let mut last = 0i64;
    let mut done = false;
    let adj_mode = rl.adjust;
    candidates(&rl, a, raw_lo, &mut b, &mut |c, bb| {
        let adj = bb.adjust(c, adj_mode)?;
        if adj <= last {
            return Ok(true);
        }
        last = adj;
        if adj >= lo {
            out.push(date_of(adj)?);
            if out.len() as i64 == n {
                done = true;
                return Ok(false);
            }
        }
        Ok(true)
    })?;
    if done {
        return Ok(out);
    }
    Err(range_msg("予定が 9999-12-31 までに足りません").with_code(dec::DATE_OUT_OF_RANGE))
}
