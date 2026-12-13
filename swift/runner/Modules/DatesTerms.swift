#if HAS_DATESTERMS
import HikariKit

// DatesTerms の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func datesTermsFunctions() -> [String: Entry] {
    return [
        "dates.terms.parse": entryX("string", "string") { a in .string(try Terms.parse(a.s(0))) },
        "dates.terms.format": entryX("string", "string") { a in .string(try Terms.format(a.s(0))) },
        "dates.terms.closing_date": entryX("date long", "date") { a in bzDate(try Terms.closingDate(a.d(0), a.i(1))) },
        "dates.terms.closing_period": entryX("date long", "list:date") { a in .list((try Terms.closingPeriod(a.d(0), a.i(1))).map { bzDate($0) }) },
        "dates.terms.closing_dates": entryX("string string int", "list:date") { a in .list((try Terms.closingDates(a.s(0), a.s(1), a.i(2))).map { bzDate($0) }) },
        "dates.terms.fiscal_month": entryX("date int enum", "string") { a in .string(try Terms.fiscalMonth(a.d(0), a.i(1), a.i(2))) },
        "dates.terms.fiscal_month_range": entryX("string int enum", "list:date") { a in .list((try Terms.fiscalMonthRange(a.s(0), a.i(1), a.i(2))).map { bzDate($0) }) },
        "dates.terms.payment_date": entryX("date string string enum", "date") { a in bzDate(try Terms.paymentDate(a.d(0), a.s(1), a.s(2), a.i(3))) },
        "dates.terms.payment_dates": entryX("string string string string enum", "list:date") { a in .list((try Terms.paymentDates(a.s(0), a.s(1), a.s(2), a.s(3), a.i(4))).map { bzDate($0) }) },
        "dates.terms.bill_due_date": entryX("date string string enum", "date") { a in bzDate(try Terms.billDueDate(a.d(0), a.s(1), a.s(2), a.i(3))) },
        "dates.terms.contract_end": entryX("date string enum", "date") { a in bzDate(try Contract.contractEnd(a.d(0), a.s(1), a.i(2))) },
        "dates.terms.warranty_end": entryX("date string", "date") { a in bzDate(try Contract.warrantyEnd(a.d(0), a.s(1))) },
        "dates.terms.renewal_end": entryX("date string int enum", "date") { a in bzDate(try Contract.renewalEnd(a.d(0), a.s(1), a.i(2), a.i(3))) },
        "dates.terms.current_term": entryX("date string date enum", "list:date") { a in .list((try Contract.currentTerm(a.d(0), a.s(1), a.d(2), a.i(3))).map { bzDate($0) }) },
        "dates.terms.notice_deadline": entryX("date string enum string enum", "date") { a in bzDate(try Contract.noticeDeadline(a.d(0), a.s(1), a.i(2), a.s(3), a.i(4))) },
        "dates.terms.prorate": entryX("long date date enum enum", "long") { a in .int(try Prorate.prorate(a.i(0), a.d(1), a.d(2), a.i(3), a.i(4))) },
        "dates.terms.prorate_business": entryX("long date date string enum", "long") { a in .int(try Prorate.prorateBusiness(a.i(0), a.d(1), a.d(2), a.s(3), a.i(4))) },
        "dates.terms.recur_next": entryX("string date date int string", "list:date") { a in .list((try Recur.recurNext(a.s(0), a.d(1), a.d(2), a.i(3), a.s(4))).map { bzDate($0) }) },
    ]
}
#endif
