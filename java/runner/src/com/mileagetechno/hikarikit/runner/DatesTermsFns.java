package com.mileagetechno.hikarikit.runner;

import static com.mileagetechno.hikarikit.runner.Reg.d;
import static com.mileagetechno.hikarikit.runner.Reg.i;
import static com.mileagetechno.hikarikit.runner.Reg.l;
import static com.mileagetechno.hikarikit.runner.Reg.s;

import com.mileagetechno.hikarikit.date.HikariKitDateException;
import com.mileagetechno.hikarikit.datescalendar.HikariKitCalendarException;
import com.mileagetechno.hikarikit.datesterms.Contract;
import com.mileagetechno.hikarikit.datesterms.Prorate;
import com.mileagetechno.hikarikit.datesterms.Recur;
import com.mileagetechno.hikarikit.datesterms.Terms;
import java.util.ArrayList;
import java.util.List;

/** dates_terms モジュール（hikarikit.datesterms）の関数。 */
public final class DatesTermsFns {
    private DatesTermsFns() {
    }

    public static void register(Reg r) {
        // カレンダーの定義の誤り（!INVALID@weekly:2 など。場所が空文字でも @ は付ける。null なら付けない）と、日付の部品の誤りの種類
        r.addErrMapFirst(e -> {
            if (e instanceof HikariKitCalendarException && ((HikariKitCalendarException) e).getWhere() != null) {
                HikariKitCalendarException c = (HikariKitCalendarException) e;
                return "!" + c.getKind().name() + "@" + c.getWhere();
            }
            return null;
        });
        r.addErrMap(e -> e instanceof HikariKitDateException ? "!" + ((HikariKitDateException) e).getKind().name() : null);
        r.add("dates.terms.parse", "string", "string", a -> Terms.parse(s(a, 0)));
        r.add("dates.terms.format", "string", "string", a -> Terms.format(s(a, 0)));
        r.add("dates.terms.closing_date", "date long", "date", a -> Terms.closingDate(d(a, 0), l(a, 1)));
        r.add("dates.terms.closing_period", "date long", "list:date", a -> objs(Terms.closingPeriod(d(a, 0), l(a, 1))));
        r.add("dates.terms.closing_dates", "string string int", "list:date",
                a -> objs(Terms.closingDates(s(a, 0), s(a, 1), i(a, 2))));
        r.add("dates.terms.fiscal_month", "date int enum", "string", a -> Terms.fiscalMonth(d(a, 0), i(a, 1), i(a, 2)));
        r.add("dates.terms.fiscal_month_range", "string int enum", "list:date",
                a -> objs(Terms.fiscalMonthRange(s(a, 0), i(a, 1), i(a, 2))));
        r.add("dates.terms.payment_date", "date string string enum", "date",
                a -> Terms.paymentDate(d(a, 0), s(a, 1), s(a, 2), i(a, 3)));
        r.add("dates.terms.payment_dates", "string string string string enum", "list:date",
                a -> objs(Terms.paymentDates(s(a, 0), s(a, 1), s(a, 2), s(a, 3), i(a, 4))));
        r.add("dates.terms.bill_due_date", "date string string enum", "date",
                a -> Terms.billDueDate(d(a, 0), s(a, 1), s(a, 2), i(a, 3)));
        r.add("dates.terms.contract_end", "date string enum", "date", a -> Contract.contractEnd(d(a, 0), s(a, 1), i(a, 2)));
        r.add("dates.terms.warranty_end", "date string", "date", a -> Contract.warrantyEnd(d(a, 0), s(a, 1)));
        r.add("dates.terms.renewal_end", "date string int enum", "date",
                a -> Contract.renewalEnd(d(a, 0), s(a, 1), i(a, 2), i(a, 3)));
        r.add("dates.terms.current_term", "date string date enum", "list:date",
                a -> objs(Contract.currentTerm(d(a, 0), s(a, 1), d(a, 2), i(a, 3))));
        r.add("dates.terms.notice_deadline", "date string enum string enum", "date",
                a -> Contract.noticeDeadline(d(a, 0), s(a, 1), i(a, 2), s(a, 3), i(a, 4)));
        r.add("dates.terms.prorate", "long date date enum enum", "long",
                a -> Prorate.prorate(l(a, 0), d(a, 1), d(a, 2), i(a, 3), i(a, 4)));
        r.add("dates.terms.prorate_business", "long date date string enum", "long",
                a -> Prorate.prorateBusiness(l(a, 0), d(a, 1), d(a, 2), s(a, 3), i(a, 4)));
        r.add("dates.terms.recur_next", "string date date int string", "list:date",
                a -> objs(Recur.recurNext(s(a, 0), d(a, 1), d(a, 2), i(a, 3), s(a, 4))));
    }

    /** 戻り値の一覧を List&lt;Object&gt; にする。 */
    private static List<Object> objs(List<?> xs) {
        return new ArrayList<Object>(xs);
    }
}
