import XCTest
@testable import HikariKit

// 正解表（dates_terms_closing.tsv, dates_terms_contract.tsv, dates_terms_payment.tsv, dates_terms_prorate.tsv, dates_terms_recur.tsv, dates_terms_terms.tsv）を、実行役と同じ関数の表で全件照合する。実行役の runner/Modules/DatesTerms.swift と同じ表（生成）。
final class DatesTermsTests: XCTestCase {
    func testVectors() throws {
        let n = try waCheck(waDatesTermsFunctions(), ["dates_terms_closing.tsv", "dates_terms_contract.tsv", "dates_terms_payment.tsv", "dates_terms_prorate.tsv", "dates_terms_recur.tsv", "dates_terms_terms.tsv"])
        XCTAssertGreaterThan(n, 0)
    }
}


// DatesTerms の関数の表（実行役）。取り決めは docs/runner-protocol.md。

func waDatesTermsFunctions() -> [String: WAEntry] {
    return [
        "dates.terms.parse": waEntryX("string", "string") { a in .string(try Terms.parse(a.s(0))) },
        "dates.terms.format": waEntryX("string", "string") { a in .string(try Terms.format(a.s(0))) },
        "dates.terms.closing_date": waEntryX("date long", "date") { a in waBzDate(try Terms.closingDate(a.d(0), a.i(1))) },
        "dates.terms.closing_period": waEntryX("date long", "list:date") { a in .list((try Terms.closingPeriod(a.d(0), a.i(1))).map { waBzDate($0) }) },
        "dates.terms.closing_dates": waEntryX("string string int", "list:date") { a in .list((try Terms.closingDates(a.s(0), a.s(1), a.i(2))).map { waBzDate($0) }) },
        "dates.terms.fiscal_month": waEntryX("date int enum", "string") { a in .string(try Terms.fiscalMonth(a.d(0), a.i(1), a.i(2))) },
        "dates.terms.fiscal_month_range": waEntryX("string int enum", "list:date") { a in .list((try Terms.fiscalMonthRange(a.s(0), a.i(1), a.i(2))).map { waBzDate($0) }) },
        "dates.terms.payment_date": waEntryX("date string string enum", "date") { a in waBzDate(try Terms.paymentDate(a.d(0), a.s(1), a.s(2), a.i(3))) },
        "dates.terms.payment_dates": waEntryX("string string string string enum", "list:date") { a in .list((try Terms.paymentDates(a.s(0), a.s(1), a.s(2), a.s(3), a.i(4))).map { waBzDate($0) }) },
        "dates.terms.bill_due_date": waEntryX("date string string enum", "date") { a in waBzDate(try Terms.billDueDate(a.d(0), a.s(1), a.s(2), a.i(3))) },
        "dates.terms.contract_end": waEntryX("date string enum", "date") { a in waBzDate(try Contract.contractEnd(a.d(0), a.s(1), a.i(2))) },
        "dates.terms.warranty_end": waEntryX("date string", "date") { a in waBzDate(try Contract.warrantyEnd(a.d(0), a.s(1))) },
        "dates.terms.renewal_end": waEntryX("date string int enum", "date") { a in waBzDate(try Contract.renewalEnd(a.d(0), a.s(1), a.i(2), a.i(3))) },
        "dates.terms.current_term": waEntryX("date string date enum", "list:date") { a in .list((try Contract.currentTerm(a.d(0), a.s(1), a.d(2), a.i(3))).map { waBzDate($0) }) },
        "dates.terms.notice_deadline": waEntryX("date string enum string enum", "date") { a in waBzDate(try Contract.noticeDeadline(a.d(0), a.s(1), a.i(2), a.s(3), a.i(4))) },
        "dates.terms.prorate": waEntryX("long date date enum enum", "long") { a in .int(try Prorate.prorate(a.i(0), a.d(1), a.d(2), a.i(3), a.i(4))) },
        "dates.terms.prorate_business": waEntryX("long date date string enum", "long") { a in .int(try Prorate.prorateBusiness(a.i(0), a.d(1), a.d(2), a.s(3), a.i(4))) },
        "dates.terms.recur_next": waEntryX("string date date int string", "list:date") { a in .list((try Recur.recurNext(a.s(0), a.d(1), a.d(2), a.i(3), a.s(4))).map { waBzDate($0) }) },
    ]
}
