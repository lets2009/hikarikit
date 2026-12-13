import assert from 'node:assert/strict';
import { test } from 'node:test';
import { Contract, Prorate, Recur, Terms } from 'hikarikit/dates_terms';
import { checkWire } from './wire.js';
import type { WireFn } from './wire.js';

const TABLES = ['dates_terms_terms.tsv', 'dates_terms_closing.tsv', 'dates_terms_payment.tsv', 'dates_terms_contract.tsv', 'dates_terms_prorate.tsv', 'dates_terms_recur.tsv'];

// ts/runner/m_dates_terms.mjs の表と同じ形: id -> [引数の型, 戻り値の型, 関数]
const FNS: Record<string, WireFn> = {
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

test('dates_terms: 全関数の正解表', () => {
  assert.equal(Object.keys(FNS).length, 18);
  const { count, list } = checkWire(TABLES, FNS);
  assert.equal(list.slice(0, 10).join('\n'), '');
  assert.ok(count > 3000);
});
