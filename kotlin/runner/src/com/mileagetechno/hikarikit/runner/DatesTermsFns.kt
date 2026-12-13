package com.mileagetechno.hikarikit.runner

import com.mileagetechno.hikarikit.date.HikariKitDateException
import com.mileagetechno.hikarikit.datescalendar.HikariKitCalendarException
import com.mileagetechno.hikarikit.datesterms.Contract
import com.mileagetechno.hikarikit.datesterms.Prorate
import com.mileagetechno.hikarikit.datesterms.Recur
import com.mileagetechno.hikarikit.datesterms.Terms

/** dates_terms モジュール（hikarikit.datesterms）の関数。 */
object DatesTermsFns {
    @JvmStatic
    fun register(r: Reg) {
        // カレンダーの定義の誤り（!INVALID@weekly:2 など。場所が空文字でも @ は付ける。null なら付けない）と、日付の部品の誤りの種類
        r.addErrMapFirst { e -> if (e is HikariKitCalendarException && e.where != null) "!" + e.kind.name + "@" + e.where else null }
        r.addErrMap { e -> if (e is HikariKitDateException) "!" + e.kind.name else null }
        r.add("dates.terms.parse", "string", "string") { a -> Terms.parse(argS(a, 0)) }
        r.add("dates.terms.format", "string", "string") { a -> Terms.format(argS(a, 0)) }
        r.add("dates.terms.closing_date", "date long", "date") { a -> Terms.closingDate(argD(a, 0), argL(a, 1)) }
        r.add("dates.terms.closing_period", "date long", "list:date") { a -> Terms.closingPeriod(argD(a, 0), argL(a, 1)) }
        r.add("dates.terms.closing_dates", "string string int", "list:date") { a -> Terms.closingDates(argS(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("dates.terms.fiscal_month", "date int enum", "string") { a -> Terms.fiscalMonth(argD(a, 0), argI(a, 1), argI(a, 2)) }
        r.add("dates.terms.fiscal_month_range", "string int enum", "list:date") { a ->
            Terms.fiscalMonthRange(argS(a, 0), argI(a, 1), argI(a, 2))
        }
        r.add("dates.terms.payment_date", "date string string enum", "date") { a ->
            Terms.paymentDate(argD(a, 0), argS(a, 1), argS(a, 2), argI(a, 3))
        }
        r.add("dates.terms.payment_dates", "string string string string enum", "list:date") { a ->
            Terms.paymentDates(argS(a, 0), argS(a, 1), argS(a, 2), argS(a, 3), argI(a, 4))
        }
        r.add("dates.terms.bill_due_date", "date string string enum", "date") { a ->
            Terms.billDueDate(argD(a, 0), argS(a, 1), argS(a, 2), argI(a, 3))
        }
        r.add("dates.terms.contract_end", "date string enum", "date") { a -> Contract.contractEnd(argD(a, 0), argS(a, 1), argI(a, 2)) }
        r.add("dates.terms.warranty_end", "date string", "date") { a -> Contract.warrantyEnd(argD(a, 0), argS(a, 1)) }
        r.add("dates.terms.renewal_end", "date string int enum", "date") { a ->
            Contract.renewalEnd(argD(a, 0), argS(a, 1), argI(a, 2), argI(a, 3))
        }
        r.add("dates.terms.current_term", "date string date enum", "list:date") { a ->
            Contract.currentTerm(argD(a, 0), argS(a, 1), argD(a, 2), argI(a, 3))
        }
        r.add("dates.terms.notice_deadline", "date string enum string enum", "date") { a ->
            Contract.noticeDeadline(argD(a, 0), argS(a, 1), argI(a, 2), argS(a, 3), argI(a, 4))
        }
        r.add("dates.terms.prorate", "long date date enum enum", "long") { a ->
            Prorate.prorate(argL(a, 0), argD(a, 1), argD(a, 2), argI(a, 3), argI(a, 4))
        }
        r.add("dates.terms.prorate_business", "long date date string enum", "long") { a ->
            Prorate.prorateBusiness(argL(a, 0), argD(a, 1), argD(a, 2), argS(a, 3), argI(a, 4))
        }
        r.add("dates.terms.recur_next", "string date date int string", "list:date") { a ->
            Recur.recurNext(argS(a, 0), argD(a, 1), argD(a, 2), argI(a, 3), argS(a, 4))
        }
    }
}
