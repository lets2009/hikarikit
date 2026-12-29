using System.Collections.Generic;
using System;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesCalendar;

namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>
    /// 契約の期間・保証・更新・通知の期限。期間 term は <c>1年</c>・<c>6か月</c>・<c>90日</c>・<c>2週間</c>・<c>1年6か月</c> など。
    /// first_day（初日の扱い）: 0 開始日を初日に入れる・1 入れない（翌日から数える）。
    /// </summary>
    public static class Contract
    {
        private const string Ka = "かヶケカヵ箇";

        /// <summary>期間の読み取りの結果（kind は 'm' か 'd'）</summary>
        internal sealed class Period
        {
            public char Kind;
            public long N;
        }

        internal static Period ParsePeriod(string text)
        {
            string s = TermsUtil.Squash(text);
            if (s.Length == 0) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            int i = 0;
            bool hasM = false, hasD = false;
            long months = 0, days = 0;
            int lastM = -1, lastD = -1;
            while (i < s.Length)
            {
                if (!(s[i] >= '0' && s[i] <= '9')) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                int j;
                long v = TermsUtil.DigitsAt(s, i, 7, out j);
                if (j >= s.Length) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                bool grpM;
                int rank;
                long mult;
                char c = s[j];
                if (c == '年' || c == 'y') { grpM = true; rank = 0; mult = 12; j += 1; }
                else if (Ka.IndexOf(c) >= 0 && TermsUtil.StartsAt(s, j + 1, "月")) { grpM = true; rank = 1; mult = 1; j += 2; }
                else if (c == '月' || c == 'm') { grpM = true; rank = 1; mult = 1; j += 1; }
                else if (TermsUtil.StartsAt(s, j, "週間")) { grpM = false; rank = 0; mult = 7; j += 2; }
                else if (c == '週' || c == 'w') { grpM = false; rank = 0; mult = 7; j += 1; }
                else if (c == '日' || c == 'd') { grpM = false; rank = 1; mult = 1; j += 1; }
                else throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                if (rank <= (grpM ? lastM : lastD)) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                if (grpM) lastM = rank; else lastD = rank;
                if (j < s.Length && s[j] == '間' && !(rank == 0 && !grpM)) j += 1;
                if (grpM) { hasM = true; months += v * mult; }
                else { hasD = true; days += v * mult; }
                i = j;
            }
            if (hasM && hasD) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            var p = new Period();
            if (hasM)
            {
                if (months == 0) throw Fail.Invalid(null, "期間が 0 です", DatesTermsErrorCodes.BadTermLength);
                if (months > TermsUtil.TermMonthsMax) throw Fail.Range("期間が長すぎます", DatesTermsErrorCodes.TermTooLong);
                p.Kind = 'm';
                p.N = months;
                return p;
            }
            if (days == 0) throw Fail.Invalid(null, "期間が 0 です", DatesTermsErrorCodes.BadTermLength);
            if (days > TermsUtil.TermDaysMax) throw Fail.Range("期間が長すぎます", DatesTermsErrorCodes.TermTooLong);
            p.Kind = 'd';
            p.N = days;
            return p;
        }

        /// <summary>base 日（通日）を起算日として n か月・n 日の期間が満了する日（通日）。月は応当日の前日、応当日がなければその月の末日（民法 143 条）</summary>
        public static long PeriodEnd(long b, char kind, long n)
        {
            if (kind == 'd') return DateCore.Chk(b + n - 1);
            Ymd p = DateCore.FromOrd(b);
            Ymd q = DateCore.YmAdd(p.Year, p.Month, n);
            if (p.Day <= DateCore.Dim(q.Year, q.Month)) return DateCore.ToOrd(q.Year, q.Month, p.Day) - 1;
            return DateCore.ToOrd(q.Year, q.Month, DateCore.Dim(q.Year, q.Month));
        }

        private static void NeedFirstDay(long firstDay)
        {
            TermsUtil.NeedEnum(firstDay, 0, 1);
        }

        private static long FirstBase(long start, long firstDay)
        {
            return firstDay == 0 ? start : DateCore.Chk(start + 1);
        }

        /// <summary>開始日 start から期間 term の契約が満了する日</summary>
        public static DateTime ContractEnd(DateTime start, string term, int firstDay)
        {
            try
            {
                NeedFirstDay(firstDay);
                Period p = ParsePeriod(term);
                return DateCore.DateOf(PeriodEnd(FirstBase(DateCore.OrdOf(start), firstDay), p.Kind, p.N));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsContractEnd, new object[] { start, term, firstDay }))
            {
                throw;
            }
        }

        /// <summary>引渡日 delivery の翌日から数えた保証期間の満了日</summary>
        public static DateTime WarrantyEnd(DateTime delivery, string term)
        {
            try
            {
                Period p = ParsePeriod(term);
                return DateCore.DateOf(PeriodEnd(DateCore.Chk(DateCore.OrdOf(delivery) + 1), p.Kind, p.N));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsWarrantyEnd, new object[] { delivery, term }))
            {
                throw;
            }
        }

        /// <summary>更新ごとの期間 term で n 回更新した後の満了日（n=0 は最初の期間の満了日。10,000 回まで）</summary>
        public static DateTime RenewalEnd(DateTime start, string term, int n, int firstDay)
        {
            try
            {
                NeedFirstDay(firstDay);
                Period p = ParsePeriod(term);
                if (n < 0) throw Fail.Invalid(null, "更新の回数が負です", DatesTermsErrorCodes.BadCount);
                if (n > TermsUtil.RenewLimit) throw Fail.Range("更新の回数は 10000 までです", DatesTermsErrorCodes.TooManyRenewals);
                long e = PeriodEnd(FirstBase(DateCore.OrdOf(start), firstDay), p.Kind, p.N);
                for (int k = 0; k < n; k++) e = PeriodEnd(DateCore.Chk(e + 1), p.Kind, p.N);
                return DateCore.DateOf(e);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsRenewalEnd, new object[] { start, term, n, firstDay }))
            {
                throw;
            }
        }

        /// <summary>日 on を含む期間 [初日, 満了日]（開始日 start から更新を繰り返したもの）。on が start より前なら !INVALID</summary>
        public static List<DateTime> CurrentTerm(DateTime start, string term, DateTime on, int firstDay)
        {
            try
            {
                NeedFirstDay(firstDay);
                Period p = ParsePeriod(term);
                long s = DateCore.OrdOf(start), o = DateCore.OrdOf(on);
                long b = FirstBase(s, firstDay);
                if (o < s) throw Fail.Invalid(null, "調べる日が開始日より前です", DatesTermsErrorCodes.OnBeforeStart);
                long frm = s, e = PeriodEnd(b, p.Kind, p.N);
                int cnt = 0;
                while (e < o)
                {
                    frm = DateCore.Chk(e + 1);
                    e = PeriodEnd(frm, p.Kind, p.N);
                    cnt++;
                    if (cnt > TermsUtil.RenewLimit) throw Fail.Range("更新の回数が 10000 を超えます", DatesTermsErrorCodes.TooManyRenewals);
                }
                return new List<DateTime> { DateCore.DateOf(frm), DateCore.DateOf(e) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsCurrentTerm, new object[] { start, term, on, firstDay }))
            {
                throw;
            }
        }

        /// <summary>
        /// 基準の日 baseDate（満了日など）から notice（<c>60日</c>・<c>3か月</c>）さかのぼった通知の期限。
        /// endMode は月の戻し方（0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）、休みの日は adjust で寄せる。
        /// </summary>
        public static DateTime NoticeDeadline(DateTime baseDate, string notice, int endMode, string calendar, int adjust)
        {
            try
            {
                TermsUtil.NeedEnum(endMode, 0, 1, 2);
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4);
                Period p = ParsePeriod(notice);
                CompanyCalendar.Cal cal = CompanyCalendar.ParseCalendar(calendar);
                long b = DateCore.OrdOf(baseDate);
                long d = p.Kind == 'd' ? DateCore.Chk(b - p.N) : DateCalc.AddMonthsOrd(b, -p.N, endMode);
                return DateCore.DateOf(TermsUtil.AdjustDay(cal, d, adjust));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsNoticeDeadline, new object[] { baseDate, notice, endMode, calendar, adjust }))
            {
                throw;
            }
        }
    }
}
