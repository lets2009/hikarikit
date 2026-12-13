// dates_terms モジュールの関数の表（id -> [引数の型, 戻り値の型, 関数]）。手本は python/runner/runner.py の _dates_terms()
// 型: int・enum は number、long は bigint、date は 'YYYY-MM-DD'、table は string[][]。
export default function dates_terms({ Contract, Prorate, Recur, Terms }) {
  return {
    'dates.terms.parse': ['string', 'string', (t) => Terms.parse(t)],
    'dates.terms.format': ['string', 'string', (t) => Terms.format(t)],
    'dates.terms.closing_date': ['date long', 'date', (d, c) => Terms.closingDate(d, c)],
    'dates.terms.closing_period': ['date long', 'list:date', (d, c) => Terms.closingPeriod(d, c)],
    'dates.terms.closing_dates': ['string string int', 'list:date', (a, b, c) => Terms.closingDates(a, b, c)],
    'dates.terms.fiscal_month': ['date int enum', 'string', (d, c, n) => Terms.fiscalMonth(d, c, n)],
    'dates.terms.fiscal_month_range': ['string int enum', 'list:date', (ym, c, n) => Terms.fiscalMonthRange(ym, c, n)],
    'dates.terms.payment_date': ['date string string enum', 'date', (d, t, c, a) => Terms.paymentDate(d, t, c, a)],
    'dates.terms.payment_dates': ['string string string string enum', 'list:date', (a, b, t, c, j) => Terms.paymentDates(a, b, t, c, j)],
    'dates.terms.bill_due_date': ['date string string enum', 'date', (d, s, c, a) => Terms.billDueDate(d, s, c, a)],
    'dates.terms.contract_end': ['date string enum', 'date', (d, t, f) => Contract.contractEnd(d, t, f)],
    'dates.terms.warranty_end': ['date string', 'date', (d, t) => Contract.warrantyEnd(d, t)],
    'dates.terms.renewal_end': ['date string int enum', 'date', (d, t, n, f) => Contract.renewalEnd(d, t, n, f)],
    'dates.terms.current_term': ['date string date enum', 'list:date', (d, t, o, f) => Contract.currentTerm(d, t, o, f)],
    'dates.terms.notice_deadline': ['date string enum string enum', 'date', (d, n, e, c, a) => Contract.noticeDeadline(d, n, e, c, a)],
    'dates.terms.prorate': ['long date date enum enum', 'long', (m, a, b, bs, r) => Prorate.prorate(m, a, b, bs, r)],
    'dates.terms.prorate_business': ['long date date string enum', 'long', (m, a, b, c, r) => Prorate.prorateBusiness(m, a, b, c, r)],
    'dates.terms.recur_next': ['string date date int string', 'list:date', (r, a, f, n, c) => Recur.recurNext(r, a, f, n, c)],
  };
}
