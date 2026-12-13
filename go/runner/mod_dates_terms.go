//go:build hikarikitrunner

package main

import (
	dt "mileage-techno.com/hikarikit/dates_terms"
)

// 締め・支払い・契約の期間モジュール（dates_terms）の関数。組み立てで外されたら、このファイルはビルドに入らない（!PROTOCOL で断る）。
func init() {
	addX("dates.terms.parse", "string", "string", func(a args) (any, error) { return dt.TermsParse(a.s(0)) })
	addX("dates.terms.format", "string", "string", func(a args) (any, error) { return dt.TermsFormat(a.s(0)) })
	addX("dates.terms.closing_date", "date long", "date", func(a args) (any, error) { return dt.TermsClosingDate(a.d(0), a.l(1)) })
	addX("dates.terms.closing_period", "date long", "list:date", func(a args) (any, error) {
		return dt.TermsClosingPeriod(a.d(0), a.l(1))
	})
	addX("dates.terms.closing_dates", "string string int", "list:date", func(a args) (any, error) {
		return dt.TermsClosingDates(a.s(0), a.s(1), a.i(2))
	})
	addX("dates.terms.fiscal_month", "date int enum", "string", func(a args) (any, error) {
		return dt.TermsFiscalMonth(a.d(0), a.i(1), a.i(2))
	})
	addX("dates.terms.fiscal_month_range", "string int enum", "list:date", func(a args) (any, error) {
		return dt.TermsFiscalMonthRange(a.s(0), a.i(1), a.i(2))
	})
	addX("dates.terms.payment_date", "date string string enum", "date", func(a args) (any, error) {
		return dt.TermsPaymentDate(a.d(0), a.s(1), a.s(2), a.i(3))
	})
	addX("dates.terms.payment_dates", "string string string string enum", "list:date", func(a args) (any, error) {
		return dt.TermsPaymentDates(a.s(0), a.s(1), a.s(2), a.s(3), a.i(4))
	})
	addX("dates.terms.bill_due_date", "date string string enum", "date", func(a args) (any, error) {
		return dt.TermsBillDueDate(a.d(0), a.s(1), a.s(2), a.i(3))
	})
	addX("dates.terms.contract_end", "date string enum", "date", func(a args) (any, error) {
		return dt.ContractEnd(a.d(0), a.s(1), a.i(2))
	})
	addX("dates.terms.warranty_end", "date string", "date", func(a args) (any, error) { return dt.WarrantyEnd(a.d(0), a.s(1)) })
	addX("dates.terms.renewal_end", "date string int enum", "date", func(a args) (any, error) {
		return dt.RenewalEnd(a.d(0), a.s(1), a.i(2), a.i(3))
	})
	addX("dates.terms.current_term", "date string date enum", "list:date", func(a args) (any, error) {
		return dt.CurrentTerm(a.d(0), a.s(1), a.d(2), a.i(3))
	})
	addX("dates.terms.notice_deadline", "date string enum string enum", "date", func(a args) (any, error) {
		return dt.NoticeDeadline(a.d(0), a.s(1), a.i(2), a.s(3), a.i(4))
	})
	addX("dates.terms.prorate", "long date date enum enum", "long", func(a args) (any, error) {
		return dt.Prorate(a.l(0), a.d(1), a.d(2), a.i(3), a.i(4))
	})
	addX("dates.terms.prorate_business", "long date date string enum", "long", func(a args) (any, error) {
		return dt.ProrateBusiness(a.l(0), a.d(1), a.d(2), a.s(3), a.i(4))
	})
	addX("dates.terms.recur_next", "string date date int string", "list:date", func(a args) (any, error) {
		return dt.RecurNext(a.s(0), a.d(1), a.d(2), a.i(3), a.s(4))
	})
}
