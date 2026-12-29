//! 締めと支払い（`dates.terms.parse` ほか）。

use crate::com_error_detail::{Lit, Look};
use crate::dates::error_codes as dec;
use crate::dates_terms::error_codes as ec;
use super::*;
use crate::bizcore::{invalid_w, parse_spec, spec_int, IntOpt, range_msg};

/// 締めと支払い。close: 締め日（0 は月末）。after と pay: 締めの月から何か月後の何日（0 は月末）か。
/// days: 締め日から何日後か（どちらか一方。無ければ -1）
pub(super) struct Terms {
    pub close: i64,
    pub after: i64,
    pub pay: i64,
    pub days: i64,
}

impl Terms {
    fn spec(&self) -> String {
        if self.days >= 0 {
            return format!("close={};days={}", self.close, self.days);
        }
        format!("close={};after={};pay={}", self.close, self.after, self.pay)
    }

    fn japanese(&self) -> String {
        let c = if self.close != 0 { format!("{}日", self.close) } else { "月末".to_string() };
        if self.days >= 0 {
            return format!("{}締め{}日後払い", c, self.days);
        }
        let p = if self.pay != 0 { format!("{}日", self.pay) } else { "末".to_string() };
        let a = if self.after <= 2 {
            ["当月", "翌月", "翌々月"][self.after as usize].to_string()
        } else {
            format!("{}か月後の", self.after)
        };
        format!("{}締め{}{}払い", c, a, p)
    }
}

fn day31(v: i64) -> i64 {
    if v == 31 {
        0
    } else {
        v
    }
}

fn spec_terms(text: &str) -> Res<Terms> {
    let spec = parse_spec(text, &["close", "after", "pay", "days"], &[])?;
    let close_v = spec_int(&spec, "close", IntOpt::new(0, 31, None))?;
    if spec.has("days") {
        for k in ["after", "pay"] {
            if spec.has(k) {
                return Err(invalid_w(k, "不正な値です").with_code(ec::SPEC_KEY_NOT_ALLOWED));
            }
        }
        return Ok(Terms {
            close: day31(close_v),
            after: 0,
            pay: 0,
            days: spec_int(&spec, "days", IntOpt::new(1, SITE_DAYS_MAX, None))?,
        });
    }
    let after = spec_int(&spec, "after", IntOpt::new(0, 120, None))?;
    let pay = spec_int(&spec, "pay", IntOpt::new(0, 31, None))?;
    Ok(Terms { close: day31(close_v), after, pay: day31(pay), days: -1 })
}

const PAY_SUFFIX: [&str; 9] = ["", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込"];

fn in_suffix(s: &[char]) -> bool {
    let t: String = s.iter().collect();
    PAY_SUFFIX.contains(&t.as_str())
}

/// 月末日・月末・末日・末・N日 を読む → (日・0 は月末, 次の位置)。読めなければ None
fn day_at(s: &[char], i: usize) -> Res<Option<(i64, usize)>> {
    for w in ["月末日", "月末", "末日", "末"] {
        if has_at(s, i, w) {
            return Ok(Some((0, i + w.chars().count())));
        }
    }
    if i < s.len() && s[i].is_ascii_digit() {
        let (n, j) = digits_at(s, i, 3)?;
        if j < s.len() && s[j] == '日' {
            if !(1..=31).contains(&n) {
                return Err(invalid("日は 1〜31 です").with_code(ec::BAD_CLOSING_DAY));
            }
            return Ok(Some((day31(n), j + 1)));
        }
    }
    Ok(None)
}

fn phrase_pay(s: &[char], i: usize, close: i64, after: i64) -> Res<Terms> {
    let (pay, j) = day_at(s, i)?.ok_or_else(|| parse_err("読み取れません").with_code(ec::UNREADABLE))?;
    if !in_suffix(&s[j..]) {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    Ok(Terms { close, after, pay, days: -1 })
}

fn phrase_terms(text: &str) -> Res<Terms> {
    let sq: String = squash(text).iter().collect();
    let mut s: Vec<char> = sq.replace('〆', "締め").chars().collect();
    if has_at(&s, 0, "毎月") {
        s = s[2..].to_vec();
    }
    let (close_v, mut i) = day_at(&s, 0)?.ok_or_else(|| parse_err("読み取れません").with_code(ec::UNREADABLE))?;
    if has_at(&s, i, "締め") {
        i += 2;
    } else if has_at(&s, i, "締") {
        i += 1;
    } else {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    // N日後払い・N日サイト
    if i < s.len() && s[i].is_ascii_digit() {
        let (n, mut j) = digits_at(&s, i, 4)?;
        if j < s.len() && s[j] == '日' && (has_at(&s, j + 1, "後") || has_at(&s, j + 1, "サイト")) {
            if !(1..=SITE_DAYS_MAX).contains(&n) {
                return Err(invalid("日数は 1〜3650 です").with_code(ec::BAD_TERM_LENGTH));
            }
            if has_at(&s, j + 1, "後") {
                j += 2;
            } else {
                j += 4;
            }
            if !in_suffix(&s[j.min(s.len())..]) {
                return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
            }
            return Ok(Terms { close: close_v, after: 0, pay: 0, days: n });
        }
        if j < s.len() && KA_CHARS.contains(s[j]) && has_at(&s, j + 1, "月後") {
            if !(1..=120).contains(&n) {
                return Err(invalid("月数は 1〜120 です").with_code(ec::BAD_TERM_LENGTH));
            }
            i = j + 3;
            if has_at(&s, i, "の") {
                i += 1;
            }
            return phrase_pay(&s, i, close_v, n);
        }
    }
    for (w, a) in [("翌々月", 2), ("翌翌月", 2), ("翌月", 1), ("当月", 0)] {
        if has_at(&s, i, w) {
            return phrase_pay(&s, i + w.chars().count(), close_v, a);
        }
    }
    Err(parse_err("読み取れません").with_code(ec::UNREADABLE))
}

/// 締めと支払いの書き方（日本語か close=…;after=…;pay=… の spec）を読む
pub(super) fn read_terms(text: &str) -> Res<Terms> {
    if text.contains('=') {
        return spec_terms(text);
    }
    phrase_terms(text)
}

fn need_close(c: i64) -> Res<()> {
    if !(0..=31).contains(&c) {
        return Err(invalid("締め日は 0〜31 です（0 と 31 は月末）").with_code(ec::BAD_CLOSING_DAY));
    }
    Ok(())
}

/// y 年 m 月の締めの期間の初日（前の月の締め日の翌日）
fn prev_close_next_day(y: i64, m: i64, c: i64) -> Res<i64> {
    if y == 1 && m == 1 {
        if c == 0 || c >= 31 {
            return Ok(1);
        }
        return Err(range_msg("0001-01 より前の締め日は扱えません").with_code(dec::DATE_OUT_OF_RANGE));
    }
    let (py, pm) = ym_add(y, m, -1)?;
    Ok(close_of(py, pm, c) + 1)
}

fn pay_ord(n: i64, t: &Terms) -> Res<i64> {
    let e = closing_ord(n, t.close)?;
    if t.days >= 0 {
        return chk(e + t.days);
    }
    let (y, m, _) = dc::from_ord(e);
    let (y2, m2) = ym_add(y, m, t.after)?;
    Ok(close_of(y2, m2, t.pay))
}

/// 期間の始まりの月で名づけるのは締め日 0〜28 だけ
fn need_naming(c: i64, naming: i64) -> Res<()> {
    if naming == 1 && c > 28 {
        return Err(invalid("期間の始まりの月で名づけるのは締め日 0〜28 だけです").with_code(ec::NAMING_CLOSING_DAY));
    }
    Ok(())
}

fn parse_ym(s: &str) -> Res<(i64, i64)> {
    dc::parse_ym(s).bz()
}

/// 締めと支払いの書き方を spec（close=20;after=1;pay=10）にする
pub fn parse(text: &str) -> Res<String> {
    parse_body(text).map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_PARSE, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn parse_body(text: &str) -> Res<String> {
    Ok(read_terms(text)?.spec())
}

/// 書き方か spec を日本語の書き方（20日締め翌月10日払い）にする
pub fn format(text: &str) -> Res<String> {
    format_body(text).map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_FORMAT, &[&text]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn format_body(text: &str) -> Res<String> {
    Ok(read_terms(text)?.japanese())
}

/// 締め日の引数（long）を確かめる（範囲の外は !INVALID）
fn closing_arg(v: i64) -> Res<i64> {
    if !(0..=31).contains(&v) {
        return Err(invalid("締め日は 0〜31 です（0 と 31 は月末）").with_code(ec::BAD_CLOSING_DAY));
    }
    Ok(v)
}

/// date を含む締めの期間の締め日。closing_day は 0〜31（0 と 31 は月末）
pub fn closing_date(date: Date, closing_day: i64) -> Res<Date> {
    closing_date_body(date, closing_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_CLOSING_DATE, &[&Lit("日付"), &closing_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn closing_date_body(date: Date, closing_day: i64) -> Res<Date> {
    let c = closing_arg(closing_day)?;
    date_of(closing_ord(ord_of(date), c)?)
}

/// date を含む締めの期間 [初日, 締め日]
pub fn closing_period(date: Date, closing_day: i64) -> Res<Vec<Date>> {
    closing_period_body(date, closing_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_CLOSING_PERIOD, &[&Lit("日付"), &closing_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn closing_period_body(date: Date, closing_day: i64) -> Res<Vec<Date>> {
    let c = closing_arg(closing_day)?;
    let e = closing_ord(ord_of(date), c)?;
    let (y, m, _) = dc::from_ord(e);
    Ok(vec![date_of(prev_close_next_day(y, m, c)?)?, date_of(e)?])
}

/// 年月 from〜to（YYYY-MM）の月ごとの締め日の一覧。1,200 か月まで
pub fn closing_dates(from_ym: &str, to_ym: &str, closing_day: i64) -> Res<Vec<Date>> {
    closing_dates_body(from_ym, to_ym, closing_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_CLOSING_DATES, &[&from_ym, &to_ym, &closing_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn closing_dates_body(from_ym: &str, to_ym: &str, closing_day: i64) -> Res<Vec<Date>> {
    let (ya, ma) = parse_ym(from_ym)?;
    let (yb, mb) = parse_ym(to_ym)?;
    need_close(closing_day)?;
    let cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if cnt > MONTH_LIMIT {
        return Err(range_msg("月の一覧は 1200 か月までです").with_code(ec::TOO_MANY_MONTHS));
    }
    let mut out = Vec::new();
    for k in 0..cnt {
        let (y, m) = ym_add(ya, ma, k)?;
        out.push(date_of(close_of(y, m, closing_day))?);
    }
    Ok(out)
}

/// date の月度（YYYY-MM）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）
pub fn fiscal_month(date: Date, closing_day: i64, naming: i64) -> Res<String> {
    fiscal_month_body(date, closing_day, naming)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_FISCAL_MONTH, &[&Lit("日付"), &closing_day, &naming]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_month_body(date: Date, closing_day: i64, naming: i64) -> Res<String> {
    need_enum(naming, &[0, 1])?;
    need_close(closing_day)?;
    need_naming(closing_day, naming)?;
    let (mut y, mut m, _) = dc::from_ord(closing_ord(ord_of(date), closing_day)?);
    if naming == 1 && closing_day != 0 {
        let t = ym_add(y, m, -1)?;
        y = t.0;
        m = t.1;
    }
    Ok(dc::fmt_ym(y, m))
}

/// 月度 ym（YYYY-MM）の期間 [初日, 末日]
pub fn fiscal_month_range(ym: &str, closing_day: i64, naming: i64) -> Res<Vec<Date>> {
    fiscal_month_range_body(ym, closing_day, naming)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_FISCAL_MONTH_RANGE, &[&ym, &closing_day, &naming]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn fiscal_month_range_body(ym: &str, closing_day: i64, naming: i64) -> Res<Vec<Date>> {
    need_enum(naming, &[0, 1])?;
    let (y, m) = parse_ym(ym)?;
    need_close(closing_day)?;
    need_naming(closing_day, naming)?;
    if naming == 1 && closing_day != 0 {
        let (y2, m2) = ym_add(y, m, 1)?;
        return Ok(vec![date_of(close_of(y, m, closing_day) + 1)?, date_of(close_of(y2, m2, closing_day))?]);
    }
    Ok(vec![date_of(prev_close_next_day(y, m, closing_day)?)?, date_of(close_of(y, m, closing_day))?])
}

/// 取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）
pub fn payment_date(date: Date, terms_text: &str, calendar: &str, adjust: i64) -> Res<Date> {
    payment_date_body(date, terms_text, calendar, adjust)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_PAYMENT_DATE, &[&Lit("日付"), &terms_text, &calendar, &adjust]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn payment_date_body(date: Date, terms_text: &str, calendar: &str, adjust: i64) -> Res<Date> {
    need_enum(adjust, &[0, 1, 2, 3, 4])?;
    let t = read_terms(terms_text)?;
    let cal = parse_calendar(calendar)?;
    date_of(adjust_day(&cal, pay_ord(ord_of(date), &t)?, adjust)?)
}

/// 年月 from〜to の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで
pub fn payment_dates(from_ym: &str, to_ym: &str, terms_text: &str, calendar: &str, adjust: i64) -> Res<Vec<Date>> {
    payment_dates_body(from_ym, to_ym, terms_text, calendar, adjust)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_PAYMENT_DATES, &[&from_ym, &to_ym, &terms_text, &calendar, &adjust]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn payment_dates_body(from_ym: &str, to_ym: &str, terms_text: &str, calendar: &str, adjust: i64) -> Res<Vec<Date>> {
    need_enum(adjust, &[0, 1, 2, 3, 4])?;
    let (ya, ma) = parse_ym(from_ym)?;
    let (yb, mb) = parse_ym(to_ym)?;
    let t = read_terms(terms_text)?;
    let cal = parse_calendar(calendar)?;
    let cnt = (yb * 12 + mb) - (ya * 12 + ma) + 1;
    if cnt > MONTH_LIMIT {
        return Err(range_msg("月の一覧は 1200 か月までです").with_code(ec::TOO_MANY_MONTHS));
    }
    let mut out = Vec::new();
    for k in 0..cnt {
        let (y, m) = ym_add(ya, ma, k)?;
        out.push(date_of(adjust_day(&cal, pay_ord(close_of(y, m, t.close), &t)?, adjust)?)?);
    }
    Ok(out)
}

/// 手形のサイト（90日・3か月・90d・3m）の満期日。休みの日は adjust で寄せる
pub fn bill_due_date(date: Date, site: &str, calendar: &str, adjust: i64) -> Res<Date> {
    bill_due_date_body(date, site, calendar, adjust)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_BILL_DUE_DATE, &[&Lit("日付"), &site, &calendar, &adjust]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn bill_due_date_body(date: Date, site: &str, calendar: &str, adjust: i64) -> Res<Date> {
    need_enum(adjust, &[0, 1, 2, 3, 4])?;
    let s = squash(site);
    if s.is_empty() {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    let (v, j) = digits_at(&s, 0, 6)?;
    let rest: String = s[j..].iter().collect();
    let kind = match rest.as_str() {
        "日" | "d" | "日間" => 'd',
        "m" | "か月" | "ヶ月" | "ケ月" | "カ月" | "ヵ月" | "箇月" | "月" => 'm',
        _ => return Err(parse_err("読み取れません").with_code(ec::UNREADABLE)),
    };
    if v < 1 {
        return Err(invalid("サイトは 1 以上です").with_code(ec::BAD_TERM_LENGTH));
    }
    let cal = parse_calendar(calendar)?;
    let base = ord_of(date);
    let d = if kind == 'd' {
        if v > SITE_DAYS_MAX {
            return Err(range_msg("日数は 3650 までです").with_code(ec::TERM_TOO_LONG));
        }
        chk(base + v)?
    } else {
        if v > SITE_MONTHS_MAX {
            return Err(range_msg("月数は 120 までです").with_code(ec::TERM_TOO_LONG));
        }
        crate::dates_calc::add_months_ord(base, v, 0).bz()?
    };
    date_of(adjust_day(&cal, d, adjust)?)
}
