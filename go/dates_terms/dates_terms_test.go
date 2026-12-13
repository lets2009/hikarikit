package datesterms

import (
	"errors"
	"testing"

	cc "mileage-techno.com/hikarikit/dates_calendar"
	"mileage-techno.com/hikarikit/internal/vectors"
)

var tables = []string{"dates_terms_terms.tsv", "dates_terms_closing.tsv", "dates_terms_payment.tsv", "dates_terms_contract.tsv",
	"dates_terms_prorate.tsv", "dates_terms_recur.tsv"}

func extra(err error) (string, bool) {
	var ce *cc.CalendarError
	if errors.As(err, &ce) {
		if ce.Where != nil {
			return "!INVALID@" + *ce.Where, true
		}
		return "!INVALID", true
	}
	return "", false
}

type A = vectors.Args

func fn(types, ret string, f func(a A) (any, error)) vectors.WFn {
	return vectors.WFn{Types: types, Ret: ret, Call: f}
}

var fns = map[string]vectors.WFn{
	"dates.terms.parse":  fn("string", "string", func(a A) (any, error) { return TermsParse(a.S(0)) }),
	"dates.terms.format": fn("string", "string", func(a A) (any, error) { return TermsFormat(a.S(0)) }),
	"dates.terms.closing_date": fn("date long", "date", func(a A) (any, error) {
		return TermsClosingDate(a.D(0), a.L(1))
	}),
	"dates.terms.closing_period": fn("date long", "list:date", func(a A) (any, error) {
		return TermsClosingPeriod(a.D(0), a.L(1))
	}),
	"dates.terms.closing_dates": fn("string string int", "list:date", func(a A) (any, error) {
		return TermsClosingDates(a.S(0), a.S(1), a.I(2))
	}),
	"dates.terms.fiscal_month": fn("date int enum", "string", func(a A) (any, error) {
		return TermsFiscalMonth(a.D(0), a.I(1), a.I(2))
	}),
	"dates.terms.fiscal_month_range": fn("string int enum", "list:date", func(a A) (any, error) {
		return TermsFiscalMonthRange(a.S(0), a.I(1), a.I(2))
	}),
	"dates.terms.payment_date": fn("date string string enum", "date", func(a A) (any, error) {
		return TermsPaymentDate(a.D(0), a.S(1), a.S(2), a.I(3))
	}),
	"dates.terms.payment_dates": fn("string string string string enum", "list:date", func(a A) (any, error) {
		return TermsPaymentDates(a.S(0), a.S(1), a.S(2), a.S(3), a.I(4))
	}),
	"dates.terms.bill_due_date": fn("date string string enum", "date", func(a A) (any, error) {
		return TermsBillDueDate(a.D(0), a.S(1), a.S(2), a.I(3))
	}),
	"dates.terms.contract_end": fn("date string enum", "date", func(a A) (any, error) {
		return ContractEnd(a.D(0), a.S(1), a.I(2))
	}),
	"dates.terms.warranty_end": fn("date string", "date", func(a A) (any, error) { return WarrantyEnd(a.D(0), a.S(1)) }),
	"dates.terms.renewal_end": fn("date string int enum", "date", func(a A) (any, error) {
		return RenewalEnd(a.D(0), a.S(1), a.I(2), a.I(3))
	}),
	"dates.terms.current_term": fn("date string date enum", "list:date", func(a A) (any, error) {
		return CurrentTerm(a.D(0), a.S(1), a.D(2), a.I(3))
	}),
	"dates.terms.notice_deadline": fn("date string enum string enum", "date", func(a A) (any, error) {
		return NoticeDeadline(a.D(0), a.S(1), a.I(2), a.S(3), a.I(4))
	}),
	"dates.terms.prorate": fn("long date date enum enum", "long", func(a A) (any, error) {
		return Prorate(a.L(0), a.D(1), a.D(2), a.I(3), a.I(4))
	}),
	"dates.terms.prorate_business": fn("long date date string enum", "long", func(a A) (any, error) {
		return ProrateBusiness(a.L(0), a.D(1), a.D(2), a.S(3), a.I(4))
	}),
	"dates.terms.recur_next": fn("string date date int string", "list:date", func(a A) (any, error) {
		return RecurNext(a.S(0), a.D(1), a.D(2), a.I(3), a.S(4))
	}),
}

func TestVectors(t *testing.T) {
	if len(fns) != 18 {
		t.Fatalf("関数の数: %d", len(fns))
	}
	if n := vectors.CheckWire(t, tables, fns, 1, extra); n < 1000 {
		t.Fatalf("照合した行が少なすぎます: %d", n)
	}
}
