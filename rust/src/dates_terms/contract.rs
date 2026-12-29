//! 契約の期間（`dates.terms.contract_end` ほか）。

use crate::com_error_detail::{Lit, Look};
use crate::dates_terms::error_codes as ec;
use super::*;
use crate::bizcore::range_msg;

/// 90日・90d・3か月・3m・1年・1年6か月・2週間・1週間3日 など → ('m' か 'd', 数)。
/// 月の仲間（年・月）と日の仲間（週・日）を混ぜると !PARSE。0 は !INVALID
pub(crate) fn parse_period(text: &str) -> Res<(char, i64)> {
    let s = squash(text);
    if s.is_empty() {
        return Err(parse_err("読み取れません").with_code(ec::UNREADABLE));
    }
    let bad = || parse_err("読み取れません").with_code(ec::UNREADABLE);
    let mut i = 0;
    let (mut months, mut days) = (-1i64, -1i64);
    let (mut last_m, mut last_d) = (-1i64, -1i64);
    while i < s.len() {
        if !s[i].is_ascii_digit() {
            return Err(bad());
        }
        let (v, mut j) = digits_at(&s, i, 7)?;
        if j >= s.len() {
            return Err(bad());
        }
        let (grp, rank, mult);
        if s[j] == '年' || s[j] == 'y' {
            (grp, rank, mult) = ('m', 0, 12);
            j += 1;
        } else if KA_CHARS.contains(s[j]) && has_at(&s, j + 1, "月") {
            (grp, rank, mult) = ('m', 1, 1);
            j += 2;
        } else if s[j] == '月' || s[j] == 'm' {
            (grp, rank, mult) = ('m', 1, 1);
            j += 1;
        } else if has_at(&s, j, "週間") {
            (grp, rank, mult) = ('d', 0, 7);
            j += 2;
        } else if s[j] == '週' || s[j] == 'w' {
            (grp, rank, mult) = ('d', 0, 7);
            j += 1;
        } else if s[j] == '日' || s[j] == 'd' {
            (grp, rank, mult) = ('d', 1, 1);
            j += 1;
        } else {
            return Err(bad());
        }
        let last = if grp == 'm' { &mut last_m } else { &mut last_d };
        if rank <= *last {
            return Err(bad());
        }
        *last = rank;
        if j < s.len() && s[j] == '間' && !(rank == 0 && grp == 'd') {
            j += 1;
        }
        if grp == 'm' {
            if months < 0 {
                months = 0;
            }
            months += v * mult;
        } else {
            if days < 0 {
                days = 0;
            }
            days += v * mult;
        }
        i = j;
    }
    if months >= 0 && days >= 0 {
        return Err(bad());
    }
    if months >= 0 {
        if months == 0 {
            return Err(invalid("期間が 0 です").with_code(ec::BAD_TERM_LENGTH));
        }
        if months > TERM_MONTHS_MAX {
            return Err(range_msg("期間が長すぎます").with_code(ec::TERM_TOO_LONG));
        }
        return Ok(('m', months));
    }
    if days == 0 {
        return Err(invalid("期間が 0 です").with_code(ec::BAD_TERM_LENGTH));
    }
    if days > TERM_DAYS_MAX {
        return Err(range_msg("期間が長すぎます").with_code(ec::TERM_TOO_LONG));
    }
    Ok(('d', days))
}

/// base 日（通日）を起算日として n か月（kind='m'）・n 日（'d'）の期間が満了する日（通日）。
/// 民法 143 条: 月は応当日の前日、応当日がなければその月の末日
pub(crate) fn period_end(base: i64, kind: char, n: i64) -> Res<i64> {
    if kind == 'd' {
        return chk(base + n - 1);
    }
    let (y, m, d) = dc::from_ord(base);
    let (y2, m2) = ym_add(y, m, n)?;
    if d <= dc::dim(y2, m2) {
        return Ok(dc::to_ord(y2, m2, d) - 1);
    }
    Ok(dc::to_ord(y2, m2, dc::dim(y2, m2)))
}

/// 期間の起算日（初日を入れるなら開始日、入れないなら翌日）
fn first_base(start: i64, first_day: i64) -> Res<i64> {
    if first_day == 0 {
        return Ok(start);
    }
    chk(start + 1)
}

/// 開始日 start から期間 term の契約が満了する日。first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）
pub fn contract_end(start: Date, term: &str, first_day: i64) -> Res<Date> {
    contract_end_body(start, term, first_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_CONTRACT_END, &[&Lit("日付"), &term, &first_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn contract_end_body(start: Date, term: &str, first_day: i64) -> Res<Date> {
    need_enum(first_day, &[0, 1])?;
    let (kind, n) = parse_period(term)?;
    date_of(period_end(first_base(ord_of(start), first_day)?, kind, n)?)
}

/// 引渡日 delivery の翌日から数えた保証期間の満了日
pub fn warranty_end(delivery: Date, term: &str) -> Res<Date> {
    warranty_end_body(delivery, term)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_WARRANTY_END, &[&Lit("日付"), &term]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn warranty_end_body(delivery: Date, term: &str) -> Res<Date> {
    let (kind, n) = parse_period(term)?;
    date_of(period_end(chk(ord_of(delivery) + 1)?, kind, n)?)
}

/// 更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）
pub fn renewal_end(start: Date, term: &str, n: i64, first_day: i64) -> Res<Date> {
    renewal_end_body(start, term, n, first_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_RENEWAL_END, &[&Lit("日付"), &term, &n, &first_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn renewal_end_body(start: Date, term: &str, n: i64, first_day: i64) -> Res<Date> {
    need_enum(first_day, &[0, 1])?;
    let (kind, k) = parse_period(term)?;
    if n < 0 {
        return Err(invalid("更新の回数が負です").with_code(ec::BAD_COUNT));
    }
    if n > RENEW_LIMIT {
        return Err(range_msg("更新の回数は 10000 までです").with_code(ec::TOO_MANY_RENEWALS));
    }
    let mut e = period_end(first_base(ord_of(start), first_day)?, kind, k)?;
    for _ in 0..n {
        e = period_end(chk(e + 1)?, kind, k)?;
    }
    date_of(e)
}

/// 日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID
pub fn current_term(start: Date, term: &str, on: Date, first_day: i64) -> Res<Vec<Date>> {
    current_term_body(start, term, on, first_day)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_CURRENT_TERM, &[&Lit("日付"), &term, &Lit("日付"), &first_day]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn current_term_body(start: Date, term: &str, on: Date, first_day: i64) -> Res<Vec<Date>> {
    need_enum(first_day, &[0, 1])?;
    let (kind, k) = parse_period(term)?;
    let (s, o) = (ord_of(start), ord_of(on));
    let base = first_base(s, first_day)?;
    if o < s {
        return Err(invalid("調べる日が開始日より前です").with_code(ec::ON_BEFORE_START));
    }
    let (mut frm, mut e) = (s, period_end(base, kind, k)?);
    let mut cnt = 0;
    while e < o {
        frm = chk(e + 1)?;
        e = period_end(frm, kind, k)?;
        cnt += 1;
        if cnt > RENEW_LIMIT {
            return Err(range_msg("更新の回数が 10000 を超えます").with_code(ec::TOO_MANY_RENEWALS));
        }
    }
    Ok(vec![date_of(frm)?, date_of(e)?])
}

/// 基準の日 base（満了日など）から notice（60日・3か月）さかのぼった通知の期限。
/// end_mode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる
pub fn notice_deadline(base: Date, notice: &str, end_mode: i64, calendar: &str, adjust: i64) -> Res<Date> {
    notice_deadline_body(base, notice, end_mode, calendar, adjust)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_NOTICE_DEADLINE, &[&Lit("日付"), &notice, &end_mode, &calendar, &adjust]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn notice_deadline_body(base: Date, notice: &str, end_mode: i64, calendar: &str, adjust: i64) -> Res<Date> {
    need_enum(end_mode, &[0, 1, 2])?;
    need_enum(adjust, &[0, 1, 2, 3, 4])?;
    let (kind, n) = parse_period(notice)?;
    let cal = parse_calendar(calendar)?;
    let b = ord_of(base);
    let d = if kind == 'd' {
        chk(b - n)?
    } else {
        crate::dates_calc::add_months_ord(b, -n, end_mode).bz()?
    };
    date_of(adjust_day(&cal, d, adjust)?)
}
