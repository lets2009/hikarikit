#if HAS_DATESTERMS
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.DatesTerms;

namespace HikariKitRunner
{
    internal static class DatesTermsFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "dates.terms.parse", "string", "string", a => Terms.Parse((string)a[0]));
            Program.Add(t, "dates.terms.format", "string", "string", a => Terms.Format((string)a[0]));
            Program.Add(t, "dates.terms.closing_date", "date long", "date", a => Terms.ClosingDate((DateTime)a[0], (long)a[1]));
            Program.Add(t, "dates.terms.closing_period", "date long", "list:date", a => Terms.ClosingPeriod((DateTime)a[0], (long)a[1]));
            Program.Add(t, "dates.terms.closing_dates", "string string int", "list:date",
                a => Terms.ClosingDates((string)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "dates.terms.fiscal_month", "date int enum", "string", a => Terms.FiscalMonth((DateTime)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.terms.fiscal_month_range", "string int enum", "list:date",
                a => Terms.FiscalMonthRange((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "dates.terms.payment_date", "date string string enum", "date",
                a => Terms.PaymentDate((DateTime)a[0], (string)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "dates.terms.payment_dates", "string string string string enum", "list:date",
                a => Terms.PaymentDates((string)a[0], (string)a[1], (string)a[2], (string)a[3], (int)a[4]));
            Program.Add(t, "dates.terms.bill_due_date", "date string string enum", "date",
                a => Terms.BillDueDate((DateTime)a[0], (string)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "dates.terms.contract_end", "date string enum", "date",
                a => Contract.ContractEnd((DateTime)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "dates.terms.warranty_end", "date string", "date", a => Contract.WarrantyEnd((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.terms.renewal_end", "date string int enum", "date",
                a => Contract.RenewalEnd((DateTime)a[0], (string)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "dates.terms.current_term", "date string date enum", "list:date",
                a => Contract.CurrentTerm((DateTime)a[0], (string)a[1], (DateTime)a[2], (int)a[3]));
            Program.Add(t, "dates.terms.notice_deadline", "date string enum string enum", "date",
                a => Contract.NoticeDeadline((DateTime)a[0], (string)a[1], (int)a[2], (string)a[3], (int)a[4]));
            Program.Add(t, "dates.terms.prorate", "long date date enum enum", "long",
                a => Prorate.ProrateAmount((long)a[0], (DateTime)a[1], (DateTime)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "dates.terms.prorate_business", "long date date string enum", "long",
                a => Prorate.ProrateBusiness((long)a[0], (DateTime)a[1], (DateTime)a[2], (string)a[3], (int)a[4]));
            Program.Add(t, "dates.terms.recur_next", "string date date int string", "list:date",
                a => Recur.RecurNext((string)a[0], (DateTime)a[1], (DateTime)a[2], (int)a[3], (string)a[4]));
        }
    }
}
#endif
