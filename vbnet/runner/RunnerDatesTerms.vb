Option Strict On
Option Explicit On
Option Infer On

Imports System
Imports System.Collections.Generic
Imports MileageTechno.HikariKit.DatesTerms

Namespace HikariKitRunner

    Friend Module RunnerDatesTerms

        Friend Sub Register(t As Dictionary(Of String, Entry))
            Add(t, "dates.terms.parse", "string", "string", Function(a) Terms.Parse(CStr(a(0))))
            Add(t, "dates.terms.format", "string", "string", Function(a) Terms.Format(CStr(a(0))))
            Add(t, "dates.terms.closing_date", "date long", "date", Function(a) Terms.ClosingDate(CDate(a(0)), CLng(a(1))))
            Add(t, "dates.terms.closing_period", "date long", "list:date", Function(a) Terms.ClosingPeriod(CDate(a(0)), CLng(a(1))))
            Add(t, "dates.terms.closing_dates", "string string int", "list:date",
                Function(a) Terms.ClosingDates(CStr(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "dates.terms.fiscal_month", "date int enum", "string", Function(a) Terms.FiscalMonth(CDate(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.terms.fiscal_month_range", "string int enum", "list:date",
                Function(a) Terms.FiscalMonthRange(CStr(a(0)), CInt(a(1)), CInt(a(2))))
            Add(t, "dates.terms.payment_date", "date string string enum", "date",
                Function(a) Terms.PaymentDate(CDate(a(0)), CStr(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "dates.terms.payment_dates", "string string string string enum", "list:date",
                Function(a) Terms.PaymentDates(CStr(a(0)), CStr(a(1)), CStr(a(2)), CStr(a(3)), CInt(a(4))))
            Add(t, "dates.terms.bill_due_date", "date string string enum", "date",
                Function(a) Terms.BillDueDate(CDate(a(0)), CStr(a(1)), CStr(a(2)), CInt(a(3))))
            Add(t, "dates.terms.contract_end", "date string enum", "date",
                Function(a) Contract.ContractEnd(CDate(a(0)), CStr(a(1)), CInt(a(2))))
            Add(t, "dates.terms.warranty_end", "date string", "date", Function(a) Contract.WarrantyEnd(CDate(a(0)), CStr(a(1))))
            Add(t, "dates.terms.renewal_end", "date string int enum", "date",
                Function(a) Contract.RenewalEnd(CDate(a(0)), CStr(a(1)), CInt(a(2)), CInt(a(3))))
            Add(t, "dates.terms.current_term", "date string date enum", "list:date",
                Function(a) Contract.CurrentTerm(CDate(a(0)), CStr(a(1)), CDate(a(2)), CInt(a(3))))
            Add(t, "dates.terms.notice_deadline", "date string enum string enum", "date",
                Function(a) Contract.NoticeDeadline(CDate(a(0)), CStr(a(1)), CInt(a(2)), CStr(a(3)), CInt(a(4))))
            Add(t, "dates.terms.prorate", "long date date enum enum", "long",
                Function(a) Prorate.ProrateAmount(CLng(a(0)), CDate(a(1)), CDate(a(2)), CInt(a(3)), CInt(a(4))))
            Add(t, "dates.terms.prorate_business", "long date date string enum", "long",
                Function(a) Prorate.ProrateBusiness(CLng(a(0)), CDate(a(1)), CDate(a(2)), CStr(a(3)), CInt(a(4))))
            Add(t, "dates.terms.recur_next", "string date date int string", "list:date",
                Function(a) Recur.RecurNext(CStr(a(0)), CDate(a(1)), CDate(a(2)), CInt(a(3)), CStr(a(4))))
        End Sub
    End Module

End Namespace
