//! 締め・支払い・契約の期間モジュール（hikarikit::dates_terms）の関数の表。

use crate::m_xdate::date;
use crate::proto::{escape, Entry, Val, E};
use hikarikit::dates::Date;
use hikarikit::dates_terms as t;

fn d(d: Date) -> String {
    d.to_string()
}

fn ds(v: Vec<Date>) -> String {
    v.into_iter().map(|x| x.to_string()).collect::<Vec<_>>().join("|")
}

fn dt(v: &Val) -> Result<Date, E> {
    date(v)
}

pub fn entries() -> Vec<Entry> {
    let e = |id, types, f| Entry { id, types, f };
    vec![
        e("dates.terms.parse", "string", |a| Ok(escape(&t::parse(a[0].str())?))),
        e("dates.terms.format", "string", |a| Ok(escape(&t::format(a[0].str())?))),
        e("dates.terms.closing_date", "date long", |a| Ok(d(t::closing_date(dt(&a[0])?, a[1].int())?))),
        e("dates.terms.closing_period", "date long", |a| Ok(ds(t::closing_period(dt(&a[0])?, a[1].int())?))),
        e("dates.terms.closing_dates", "string string int", |a| {
            Ok(ds(t::closing_dates(a[0].str(), a[1].str(), a[2].int())?))
        }),
        e("dates.terms.fiscal_month", "date int enum", |a| {
            Ok(escape(&t::fiscal_month(dt(&a[0])?, a[1].int(), a[2].int())?))
        }),
        e("dates.terms.fiscal_month_range", "string int enum", |a| {
            Ok(ds(t::fiscal_month_range(a[0].str(), a[1].int(), a[2].int())?))
        }),
        e("dates.terms.payment_date", "date string string enum", |a| {
            Ok(d(t::payment_date(dt(&a[0])?, a[1].str(), a[2].str(), a[3].int())?))
        }),
        e("dates.terms.payment_dates", "string string string string enum", |a| {
            Ok(ds(t::payment_dates(a[0].str(), a[1].str(), a[2].str(), a[3].str(), a[4].int())?))
        }),
        e("dates.terms.bill_due_date", "date string string enum", |a| {
            Ok(d(t::bill_due_date(dt(&a[0])?, a[1].str(), a[2].str(), a[3].int())?))
        }),
        e("dates.terms.contract_end", "date string enum", |a| {
            Ok(d(t::contract_end(dt(&a[0])?, a[1].str(), a[2].int())?))
        }),
        e("dates.terms.warranty_end", "date string", |a| Ok(d(t::warranty_end(dt(&a[0])?, a[1].str())?))),
        e("dates.terms.renewal_end", "date string int enum", |a| {
            Ok(d(t::renewal_end(dt(&a[0])?, a[1].str(), a[2].int(), a[3].int())?))
        }),
        e("dates.terms.current_term", "date string date enum", |a| {
            Ok(ds(t::current_term(dt(&a[0])?, a[1].str(), dt(&a[2])?, a[3].int())?))
        }),
        e("dates.terms.notice_deadline", "date string enum string enum", |a| {
            Ok(d(t::notice_deadline(dt(&a[0])?, a[1].str(), a[2].int(), a[3].str(), a[4].int())?))
        }),
        e("dates.terms.prorate", "long date date enum enum", |a| {
            Ok(t::prorate(a[0].int(), dt(&a[1])?, dt(&a[2])?, a[3].int(), a[4].int())?.to_string())
        }),
        e("dates.terms.prorate_business", "long date date string enum", |a| {
            Ok(t::prorate_business(a[0].int(), dt(&a[1])?, dt(&a[2])?, a[3].str(), a[4].int())?.to_string())
        }),
        e("dates.terms.recur_next", "string date date int string", |a| {
            Ok(ds(t::recur_next(a[0].str(), dt(&a[1])?, dt(&a[2])?, a[3].int(), a[4].str())?))
        }),
    ]
}
