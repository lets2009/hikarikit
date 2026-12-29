using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesCalendar;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>
    /// 締めと支払い（締めの期間と月度・支払日・手形のサイト）。締め日 closingDay は 0〜31（0 と 31 は月末）。
    /// カレンダー calendar は dates_calendar の定義の文字列。休みの日の寄せ方 adjust: 0 そのまま・1 翌営業日・2 前営業日・
    /// 3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌）。月度の名づけ naming: 0 期間の終わりの月・1 期間の始まりの月（締め日 0〜28 だけ）。
    /// </summary>
    public static class Terms
    {
        /// <summary>締めと支払いの読み取り結果。Close は締め日（0 は月末）。After と Pay は締めの月から何か月後の何日（0 は月末）か。Days は締め日から何日後か（どちらか一方）</summary>
        internal sealed class TermRule
        {
            public long Close;
            public long After;
            public long Pay;
            public long Days;
            public bool HasDays;

            public string Spec()
            {
                if (HasDays) return "close=" + Num.Str(Close) + ";days=" + Num.Str(Days);
                return "close=" + Num.Str(Close) + ";after=" + Num.Str(After) + ";pay=" + Num.Str(Pay);
            }

            public string Japanese()
            {
                string c = Close == 0 ? "月末" : Num.Str(Close) + "日";
                if (HasDays) return c + "締め" + Num.Str(Days) + "日後払い";
                string p = Pay == 0 ? "末" : Num.Str(Pay) + "日";
                string a;
                if (After == 0) a = "当月";
                else if (After == 1) a = "翌月";
                else if (After == 2) a = "翌々月";
                else a = Num.Str(After) + "か月後の";
                return c + "締め" + a + p + "払い";
            }
        }

        private const string Ka = "かヶケカヵ箇";
        private static readonly string[] PaySuffix = { "", "お支払い", "お支払", "支払い", "支払", "払い", "払", "振込み", "振込" };

        private static long Day31(long v)
        {
            return v == 31 ? 0 : v;
        }

        private static TermRule SpecTerms(string text)
        {
            Spec spec = Spec.Parse(text, new[] { "close", "after", "pay", "days" });
            long close = spec.Int("close", 0, 31);
            var t = new TermRule();
            if (spec.Has("days"))
            {
                foreach (string k in new[] { "after", "pay" })
                {
                    if (spec.Has(k)) throw Fail.Invalid(k, "不正な値です", DatesTermsErrorCodes.SpecKeyNotAllowed);
                }
                t.Close = Day31(close);
                t.Days = spec.Int("days", 1, TermsUtil.SiteDaysMax);
                t.HasDays = true;
                return t;
            }
            long after = spec.Int("after", 0, 120);
            long pay = spec.Int("pay", 0, 31);
            t.Close = Day31(close);
            t.After = after;
            t.Pay = Day31(pay);
            return t;
        }

        private static bool InSuffix(string rest)
        {
            foreach (string w in PaySuffix)
            {
                if (rest == w) return true;
            }
            return false;
        }

        /// <summary><c>月末日</c> <c>月末</c> <c>末日</c> <c>末</c> <c>N日</c> を読む。読めなければ false</summary>
        private static bool DayAt(string s, int i, out long day, out int next)
        {
            day = 0;
            next = i;
            foreach (string w in new[] { "月末日", "月末", "末日", "末" })
            {
                if (TermsUtil.StartsAt(s, i, w))
                {
                    day = 0;
                    next = i + w.Length;
                    return true;
                }
            }
            if (i < s.Length && s[i] >= '0' && s[i] <= '9')
            {
                int j;
                long n = TermsUtil.DigitsAt(s, i, 3, out j);
                if (j < s.Length && s[j] == '日')
                {
                    if (n < 1 || n > 31) throw Fail.Invalid(null, "日は 1〜31 です", DatesTermsErrorCodes.BadClosingDay);
                    day = Day31(n);
                    next = j + 1;
                    return true;
                }
            }
            return false;
        }

        private static TermRule PhrasePay(string s, int i, long close, long after)
        {
            long pay;
            int j;
            if (!DayAt(s, i, out pay, out j)) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            if (!InSuffix(s.Substring(j))) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            var t = new TermRule();
            t.Close = close;
            t.After = after;
            t.Pay = pay;
            return t;
        }

        private static TermRule PhraseTerms(string text)
        {
            string s = TermsUtil.Squash(text).Replace("〆", "締め");
            if (s.StartsWith("毎月", StringComparison.Ordinal)) s = s.Substring(2);
            long close;
            int i;
            if (!DayAt(s, 0, out close, out i)) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            if (TermsUtil.StartsAt(s, i, "締め")) i += 2;
            else if (TermsUtil.StartsAt(s, i, "締")) i += 1;
            else throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            if (i < s.Length && s[i] >= '0' && s[i] <= '9')
            {
                int j;
                long n = TermsUtil.DigitsAt(s, i, 4, out j);
                if (j < s.Length && s[j] == '日' && (TermsUtil.StartsAt(s, j + 1, "後") || TermsUtil.StartsAt(s, j + 1, "サイト")))
                {
                    if (n < 1 || n > TermsUtil.SiteDaysMax) throw Fail.Invalid(null, "日数は 1〜3650 です", DatesTermsErrorCodes.BadTermLength);
                    j = TermsUtil.StartsAt(s, j + 1, "後") ? j + 2 : j + 4;
                    if (!InSuffix(s.Substring(j))) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                    var t = new TermRule();
                    t.Close = close;
                    t.Days = n;
                    t.HasDays = true;
                    return t;
                }
                if (j < s.Length && Ka.IndexOf(s[j]) >= 0 && TermsUtil.StartsAt(s, j + 1, "月後"))
                {
                    if (n < 1 || n > 120) throw Fail.Invalid(null, "月数は 1〜120 です", DatesTermsErrorCodes.BadTermLength);
                    long after = n;
                    i = j + 3;
                    if (TermsUtil.StartsAt(s, i, "の")) i += 1;
                    return PhrasePay(s, i, close, after);
                }
            }
            string[] words = { "翌々月", "翌翌月", "翌月", "当月" };
            long[] afters = { 2, 2, 1, 0 };
            for (int k = 0; k < words.Length; k++)
            {
                if (TermsUtil.StartsAt(s, i, words[k])) return PhrasePay(s, i + words[k].Length, close, afters[k]);
            }
            throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
        }

        /// <summary>締めと支払いの書き方（日本語か <c>close=…;after=…;pay=…</c> の spec）を読む</summary>
        internal static TermRule ReadTerms(string text)
        {
            return text.IndexOf('=') >= 0 ? SpecTerms(text) : PhraseTerms(text);
        }

        private static void NeedClose(long c)
        {
            if (c < 0 || c > 31) throw Fail.Invalid(null, "締め日は 0〜31 です（0 と 31 は月末）", DatesTermsErrorCodes.BadClosingDay);
        }

        /// <summary>y 年 m 月の締めの期間の初日（前の月の締め日の翌日）</summary>
        private static long PrevCloseNextDay(long y, int m, long c)
        {
            if (y == 1 && m == 1)
            {
                if (c == 0 || c >= 31) return 1;
                throw Fail.Range("0001-01 より前の締め日は扱えません", DatesErrorCodes.DateOutOfRange);
            }
            Ymd p = DateCore.YmAdd((int)y, m, -1);
            return TermsUtil.CloseOf(p.Year, p.Month, c) + 1;
        }

        private static long PayOrd(long n, TermRule t)
        {
            long e = TermsUtil.ClosingOrd(n, t.Close);
            if (t.HasDays) return DateCore.Chk(e + t.Days);
            Ymd p = DateCore.FromOrd(e);
            Ymd q = DateCore.YmAdd(p.Year, p.Month, t.After);
            return TermsUtil.CloseOf(q.Year, q.Month, t.Pay);
        }

        private static void NeedNaming(long c, long naming)
        {
            if (naming == 1 && c > 28) throw Fail.Invalid(null, "期間の始まりの月で名づけるのは締め日 0〜28 だけです", DatesTermsErrorCodes.NamingClosingDay);
        }

        /// <summary>締めと支払いの書き方を spec（<c>close=20;after=1;pay=10</c>）にする</summary>
        public static string Parse(string text)
        {
            try
            {
                return ReadTerms(text).Spec();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsParse, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>書き方か spec を日本語の書き方（<c>20日締め翌月10日払い</c>）にする</summary>
        public static string Format(string text)
        {
            try
            {
                return ReadTerms(text).Japanese();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFormat, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>date を含む締めの期間の締め日</summary>
        public static DateTime ClosingDate(DateTime date, long closingDay)
        {
            try
            {
                NeedClose(closingDay);
                return DateCore.DateOf(TermsUtil.ClosingOrd(DateCore.OrdOf(date), closingDay));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingDate, new object[] { date, closingDay }))
            {
                throw;
            }
        }

        /// <summary>date を含む締めの期間 [初日, 締め日]</summary>
        public static List<DateTime> ClosingPeriod(DateTime date, long closingDay)
        {
            try
            {
                NeedClose(closingDay);
                long e = TermsUtil.ClosingOrd(DateCore.OrdOf(date), closingDay);
                Ymd p = DateCore.FromOrd(e);
                return new List<DateTime> { DateCore.DateOf(PrevCloseNextDay(p.Year, p.Month, closingDay)), DateCore.DateOf(e) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingPeriod, new object[] { date, closingDay }))
            {
                throw;
            }
        }

        /// <summary>年月 fromYm〜toYm（<c>YYYY-MM</c>）の月ごとの締め日の一覧。1,200 か月まで</summary>
        public static List<DateTime> ClosingDates(string fromYm, string toYm, int closingDay)
        {
            try
            {
                Ymd a = DateCore.ParseYm(fromYm);
                Ymd b = DateCore.ParseYm(toYm);
                NeedClose(closingDay);
                long cnt = ((long)b.Year * 12 + b.Month) - ((long)a.Year * 12 + a.Month) + 1;
                if (cnt > TermsUtil.MonthLimit) throw Fail.Range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TooManyMonths);
                var outl = new List<DateTime>();
                for (long k = 0; k < cnt; k++)
                {
                    Ymd p = DateCore.YmAdd(a.Year, a.Month, k);
                    outl.Add(DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay)));
                }
                return outl;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsClosingDates, new object[] { fromYm, toYm, closingDay }))
            {
                throw;
            }
        }

        /// <summary>date の月度（<c>YYYY-MM</c>）。naming 0 は期間の終わりの月、1 は期間の始まりの月（締め日 0〜28 だけ）</summary>
        public static string FiscalMonth(DateTime date, int closingDay, int naming)
        {
            try
            {
                TermsUtil.NeedEnum(naming, 0, 1);
                NeedClose(closingDay);
                NeedNaming(closingDay, naming);
                Ymd p = DateCore.FromOrd(TermsUtil.ClosingOrd(DateCore.OrdOf(date), closingDay));
                if (naming == 1 && closingDay != 0) p = DateCore.YmAdd(p.Year, p.Month, -1);
                return DateCore.FmtYm(p.Year, p.Month);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFiscalMonth, new object[] { date, closingDay, naming }))
            {
                throw;
            }
        }

        /// <summary>月度 ym（<c>YYYY-MM</c>）の期間 [初日, 末日]</summary>
        public static List<DateTime> FiscalMonthRange(string ym, int closingDay, int naming)
        {
            try
            {
                TermsUtil.NeedEnum(naming, 0, 1);
                Ymd p = DateCore.ParseYm(ym);
                NeedClose(closingDay);
                NeedNaming(closingDay, naming);
                if (naming == 1 && closingDay != 0)
                {
                    Ymd q = DateCore.YmAdd(p.Year, p.Month, 1);
                    return new List<DateTime>
                    {
                        DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay) + 1),
                        DateCore.DateOf(TermsUtil.CloseOf(q.Year, q.Month, closingDay))
                    };
                }
                return new List<DateTime>
                {
                    DateCore.DateOf(PrevCloseNextDay(p.Year, p.Month, closingDay)),
                    DateCore.DateOf(TermsUtil.CloseOf(p.Year, p.Month, closingDay))
                };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsFiscalMonthRange, new object[] { ym, closingDay, naming }))
            {
                throw;
            }
        }

        /// <summary>取引日 date の支払日。terms は締めと支払いの書き方、calendar は会社のカレンダーの定義、adjust は休みの日の寄せ方（0〜4）</summary>
        public static DateTime PaymentDate(DateTime date, string terms, string calendar, int adjust)
        {
            try
            {
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4);
                TermRule t = ReadTerms(terms);
                CompanyCalendar.Cal cal = CompanyCalendar.ParseCalendar(calendar);
                return DateCore.DateOf(TermsUtil.AdjustDay(cal, PayOrd(DateCore.OrdOf(date), t), adjust));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsPaymentDate, new object[] { date, terms, calendar, adjust }))
            {
                throw;
            }
        }

        /// <summary>年月 fromYm〜toYm の月ごとの支払日の一覧（その月の締め日の分）。1,200 か月まで</summary>
        public static List<DateTime> PaymentDates(string fromYm, string toYm, string terms, string calendar, int adjust)
        {
            try
            {
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4);
                Ymd a = DateCore.ParseYm(fromYm);
                Ymd b = DateCore.ParseYm(toYm);
                TermRule t = ReadTerms(terms);
                CompanyCalendar.Cal cal = CompanyCalendar.ParseCalendar(calendar);
                long cnt = ((long)b.Year * 12 + b.Month) - ((long)a.Year * 12 + a.Month) + 1;
                if (cnt > TermsUtil.MonthLimit) throw Fail.Range("月の一覧は 1200 か月までです", DatesTermsErrorCodes.TooManyMonths);
                var outl = new List<DateTime>();
                for (long k = 0; k < cnt; k++)
                {
                    Ymd p = DateCore.YmAdd(a.Year, a.Month, k);
                    outl.Add(DateCore.DateOf(TermsUtil.AdjustDay(cal, PayOrd(TermsUtil.CloseOf(p.Year, p.Month, t.Close), t), adjust)));
                }
                return outl;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsPaymentDates, new object[] { fromYm, toYm, terms, calendar, adjust }))
            {
                throw;
            }
        }

        /// <summary>手形のサイト（<c>90日</c>・<c>3か月</c>・<c>90d</c>・<c>3m</c>）の満期日。休みの日は adjust で寄せる</summary>
        public static DateTime BillDueDate(DateTime date, string site, string calendar, int adjust)
        {
            try
            {
                TermsUtil.NeedEnum(adjust, 0, 1, 2, 3, 4);
                string s = TermsUtil.Squash(site);
                if (s.Length == 0) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                int j;
                long v = TermsUtil.DigitsAt(s, 0, 6, out j);
                string rest = s.Substring(j);
                char kind;
                if (rest == "日" || rest == "d" || rest == "日間") kind = 'd';
                else if (Array.IndexOf(new[] { "m", "か月", "ヶ月", "ケ月", "カ月", "ヵ月", "箇月", "月" }, rest) >= 0) kind = 'm';
                else throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
                if (v < 1) throw Fail.Invalid(null, "サイトは 1 以上です", DatesTermsErrorCodes.BadTermLength);
                CompanyCalendar.Cal cal = CompanyCalendar.ParseCalendar(calendar);
                long b = DateCore.OrdOf(date);
                long d;
                if (kind == 'd')
                {
                    if (v > TermsUtil.SiteDaysMax) throw Fail.Range("日数は 3650 までです", DatesTermsErrorCodes.TermTooLong);
                    d = DateCore.Chk(b + v);
                }
                else
                {
                    if (v > TermsUtil.SiteMonthsMax) throw Fail.Range("月数は 120 までです", DatesTermsErrorCodes.TermTooLong);
                    d = DateCalc.AddMonthsOrd(b, v, 0);
                }
                return DateCore.DateOf(TermsUtil.AdjustDay(cal, d, adjust));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsBillDueDate, new object[] { date, site, calendar, adjust }))
            {
                throw;
            }
        }
    }
}
