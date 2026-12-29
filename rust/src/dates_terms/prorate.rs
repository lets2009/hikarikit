//! 日割り（`dates.terms.prorate` ほか）。

use crate::com_error_detail::{Lit, Look};
use crate::dates_calc::error_codes as cec;
use crate::dates_terms::error_codes as ec;
use super::*;
use crate::bizcore::{range_msg, round_div};

fn prorate_args(amount: i64, a: i64, b: i64) -> Res<(i64, i64, i64, i64)> {
    if amount < 0 {
        return Err(invalid("金額が負です").with_code(ec::NEGATIVE_AMOUNT));
    }
    if amount > AMOUNT_MAX_PRORA {
        return Err(range_msg("金額は 10^12 までです").with_code(ec::AMOUNT_TOO_LARGE));
    }
    if a > b {
        return Err(invalid("開始が終了より後です").with_code(cec::END_BEFORE_START));
    }
    let (ya, ma, da) = dc::from_ord(a);
    let (yb, mb, db) = dc::from_ord(b);
    if ya != yb || ma != mb {
        return Err(invalid("開始と終了は同じ月です").with_code(ec::NOT_SAME_MONTH));
    }
    Ok((ya, ma, da, db))
}

/// 月額 amount を from_date〜to_date の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。
/// 月の初日から末日までなら amount そのまま。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型
pub fn prorate(amount: i64, from_date: Date, to_date: Date, basis: i64, mode: i64) -> Res<i64> {
    prorate_body(amount, from_date, to_date, basis, mode)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_PRORATE, &[&amount, &Lit("日付"), &Lit("日付"), &basis, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn prorate_body(amount: i64, from_date: Date, to_date: Date, basis: i64, mode: i64) -> Res<i64> {
    need_enum(basis, &[0, 1])?;
    need_enum(mode, &[0, 1, 2, 3])?;
    let (a, b) = (ord_of(from_date), ord_of(to_date));
    let (y, m, da, db) = prorate_args(amount, a, b)?;
    let dm = dc::dim(y, m);
    if da == 1 && db == dm {
        return Ok(amount);
    }
    let days = b - a + 1;
    if basis == 0 {
        return round_div(amount * days, dm, mode as i32);
    }
    // 月の全日（31 日）はここへ来る前に全額で返している。残りは 30 日以下
    round_div(amount * days, 30, mode as i32)
}

/// 月額 amount を営業日の数で日割りする（その月の営業日のうち from_date〜to_date にある日数 ÷ その月の営業日数）
pub fn prorate_business(amount: i64, from_date: Date, to_date: Date, calendar: &str, mode: i64) -> Res<i64> {
    prorate_business_body(amount, from_date, to_date, calendar, mode)
        .map_err(|e| e.look(crate::dates_terms::error_codes::LOOK_TERMS_PRORATE_BUSINESS, &[&amount, &Lit("日付"), &Lit("日付"), &calendar, &mode]))
}

// 中身（エラーの文に「見る引数」を足す前）
fn prorate_business_body(amount: i64, from_date: Date, to_date: Date, calendar: &str, mode: i64) -> Res<i64> {
    need_enum(mode, &[0, 1, 2, 3])?;
    let (a, b) = (ord_of(from_date), ord_of(to_date));
    let (y, m, _, _) = prorate_args(amount, a, b)?;
    let cal = parse_calendar(calendar)?;
    let first = dc::to_ord(y, m, 1);
    let last = dc::to_ord(y, m, dc::dim(y, m));
    let mut den = 0i64;
    for n in first..=last {
        if cal.is_bd(n).bz()? {
            den += 1;
        }
    }
    if den == 0 {
        return Err(invalid("その月に営業日がありません").with_code(ec::NO_BUSINESS_DAY_IN_MONTH));
    }
    let mut num = 0i64;
    for n in a..=b {
        if cal.is_bd(n).bz()? {
            num += 1;
        }
    }
    round_div(amount * num, den, mode as i32)
}
