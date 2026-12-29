using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Dates;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesCalendar;

namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>繰り返しの予定（関数 id dates.terms.recur_next）</summary>
    public static class Recur
    {
        private static readonly string[] RecCommon = { "type", "include", "adjust" };
        private static readonly string[] Wd = { "mon", "tue", "wed", "thu", "fri", "sat", "sun" };
        private const int RecScanLimit = 200000;
        private const int RecBack = 62;                 // 寄せた日が起点以降のものを数えるため、起点の何日前の予定から数え始めるか

        /// <summary>カレンダーを引く回数の上限（1 回の呼び出しで。超えたら !RANGE）</summary>
        private const int RecBdBudget = 300000;

        private sealed class Rule
        {
            public string Type;
            public long Interval;
            public long Include;
            public long Adjust;
            public string Short;
            public List<int> Weekdays;
            public int Weekday;
            public long Day;
            public long Month;
            public long Nth;
        }

        private static string[] KeysOf(string typ)
        {
            switch (typ)
            {
                case "daily": return new[] { "interval" };
                case "weekly": return new[] { "interval", "weekday" };
                case "monthly_day": return new[] { "interval", "day", "short" };
                case "monthly_end": return new[] { "interval" };
                case "monthly_nth": return new[] { "interval", "nth", "weekday" };
                case "monthly_bd": return new[] { "interval", "nth" };
                case "yearly": return new[] { "interval", "month", "day", "short" };
            }
            return null;
        }

        private static long IntervalMax(string typ)
        {
            switch (typ)
            {
                case "daily": return 3700;
                case "weekly": return 520;
                case "yearly": return 100;
            }
            return 120;
        }

        private static Rule ParseRule(string rule)
        {
            var allowed = new List<string>(RecCommon);
            allowed.AddRange(new[] { "interval", "weekday", "day", "short", "nth", "month" });
            Spec spec = Spec.Parse(rule, allowed);
            string typ = spec.Get("type");
            string[] keys = typ == null ? null : KeysOf(typ);
            if (keys == null) throw Fail.Invalid("type", "type", DatesTermsErrorCodes.BadRule);
            foreach (string k in spec.Names)
            {
                if (Array.IndexOf(RecCommon, k) < 0 && Array.IndexOf(keys, k) < 0) throw Fail.Invalid(k, "不正な値です", DatesTermsErrorCodes.SpecKeyNotAllowed);
            }
            var r = new Rule();
            r.Type = typ;
            r.Interval = spec.IntOr("interval", 1, 1, IntervalMax(typ));
            r.Include = spec.IntOr("include", 0, 0, 1);
            r.Adjust = spec.IntOr("adjust", 0, 0, 4);
            if (Array.IndexOf(keys, "short") >= 0)
            {
                string sh = spec.Has("short") ? spec.Get("short") : "clip";
                if (sh != "clip" && sh != "skip") throw Fail.Invalid("short", "short", DatesTermsErrorCodes.BadRule);
                r.Short = sh;
            }
            if (typ == "weekly")
            {
                if (!spec.Has("weekday")) throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule);
                string[] items = spec.Get("weekday").Split(',');
                var set = new SortedSet<int>();
                foreach (string t in items)
                {
                    int ix = Array.IndexOf(Wd, t);
                    if (ix < 0) throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule);
                    set.Add(ix + 1);
                }
                r.Weekdays = new List<int>(set);
            }
            if (typ == "monthly_day") r.Day = spec.Int("day", 1, 31);
            if (typ == "monthly_nth")
            {
                long nth = spec.Int("nth", -5, 5);
                if (nth == 0) throw Fail.Invalid("nth", "nth", DatesTermsErrorCodes.BadRule);
                r.Nth = nth;
                string wd = spec.Get("weekday");
                int ix = wd == null ? -1 : Array.IndexOf(Wd, wd);
                if (ix < 0) throw Fail.Invalid("weekday", "weekday", DatesTermsErrorCodes.BadRule);
                r.Weekday = ix + 1;
            }
            if (typ == "monthly_bd")
            {
                long nth = spec.Int("nth", -23, 23);
                if (nth == 0) throw Fail.Invalid("nth", "nth", DatesTermsErrorCodes.BadRule);
                r.Nth = nth;
            }
            if (typ == "yearly")
            {
                r.Month = spec.Int("month", 1, 12);
                r.Day = spec.Int("day", 1, 31);
                if (r.Day > DateCore.Dim(2000, (int)r.Month)) throw Fail.Invalid("day", "day", DatesTermsErrorCodes.BadRule);
            }
            return r;
        }

        /// <summary>anchor 以降で lo 以上の元の予定の日（寄せる前）を昇順に出す。9999-12-31 を超えたら終わり（遅延評価。カレンダーを引く回数の数え方が Python と同じ順になる）</summary>
        private static IEnumerable<long> Candidates(Rule r, long anchor, long lo, Budget cal)
        {
            string typ = r.Type;
            long itv = r.Interval;
            long scans = 0;
            if (typ == "daily")
            {
                long k = Math.Max(0, -DateCore.FloorDiv(anchor - lo, itv));
                while (true)
                {
                    long c = anchor + k * itv;
                    if (c > DateCore.MaxOrd) yield break;
                    yield return c;
                    k++;
                }
            }
            if (typ == "weekly")
            {
                long w0 = anchor - (DateCore.IsoWd(anchor) - 1);
                long step = 7 * itv;
                long k = Math.Max(0, DateCore.FloorDiv(lo - w0, step));
                while (true)
                {
                    long bs = w0 + k * step;
                    if (bs > DateCore.MaxOrd) yield break;
                    foreach (int wd in r.Weekdays)
                    {
                        long c = bs + wd - 1;
                        if (c >= anchor && c >= lo)
                        {
                            if (c > DateCore.MaxOrd) yield break;
                            yield return c;
                        }
                    }
                    k++;
                }
            }
            Ymd ap = DateCore.FromOrd(anchor);
            int ay = ap.Year, am = ap.Month;
            if (typ == "yearly")
            {
                long k = Math.Max(0, DateCore.FloorDiv(DateCore.FromOrd(lo).Year - ay, itv));
                while (true)
                {
                    long y = ay + k * itv;
                    if (y > 9999) yield break;
                    scans++;
                    if (scans > RecScanLimit) throw Fail.Range("探す範囲が広すぎます", DatesTermsErrorCodes.SearchTooWide);
                    int mo = (int)r.Month;
                    long d = r.Day;
                    long c = -1;
                    if (d <= DateCore.Dim(y, mo)) c = DateCore.ToOrd(y, mo, (int)d);
                    else if (r.Short == "clip") c = DateCore.ToOrd(y, mo, DateCore.Dim(y, mo));
                    if (c >= 0 && c >= anchor && c >= lo) yield return c;
                    k++;
                }
            }
            long idx0 = (long)ay * 12 + am - 1;
            Ymd lp = DateCore.FromOrd(lo);
            long kk = Math.Max(0, DateCore.FloorDiv((long)lp.Year * 12 + lp.Month - 1 - idx0, itv));
            while (true)
            {
                long t = idx0 + kk * itv;
                long y = DateCore.FloorDiv(t, 12);
                int m = (int)DateCore.FloorMod(t, 12) + 1;
                if (y > 9999) yield break;
                scans++;
                if (scans > RecScanLimit) throw Fail.Range("探す範囲が広すぎます", DatesTermsErrorCodes.SearchTooWide);
                int dm = DateCore.Dim(y, m);
                long c = -1;
                if (typ == "monthly_day")
                {
                    if (r.Day <= dm) c = DateCore.ToOrd(y, m, (int)r.Day);
                    else if (r.Short == "clip") c = DateCore.ToOrd(y, m, dm);
                }
                else if (typ == "monthly_end")
                {
                    c = DateCore.ToOrd(y, m, dm);
                }
                else if (typ == "monthly_nth")
                {
                    long nth = r.Nth;
                    long wd = r.Weekday;
                    long day;
                    if (nth > 0)
                    {
                        long first = DateCore.ToOrd(y, m, 1);
                        day = 1 + DateCore.FloorMod(wd - DateCore.IsoWd(first), 7) + (nth - 1) * 7;
                    }
                    else
                    {
                        long last = DateCore.ToOrd(y, m, dm);
                        day = dm - DateCore.FloorMod(DateCore.IsoWd(last) - wd, 7) - (-nth - 1) * 7;
                    }
                    if (day >= 1 && day <= dm) c = DateCore.ToOrd(y, m, (int)day);
                }
                else
                {
                    long got = -1;
                    bool ok = true;
                    try
                    {
                        got = cal.NthBd((int)y, m, (int)r.Nth);
                    }
                    catch (HikariKitDateException e)
                    {
                        if (e.Kind != HikariKitDateErrorKind.Invalid) throw;
                        ok = false;
                    }
                    if (ok) c = got;
                }
                if (c >= 0 && c >= anchor && c >= lo) yield return c;
                kk++;
            }
        }

        /// <summary>カレンダーを引く回数を数えながら、寄せる・第 n 営業日を求める（手本の _Budget と同じ順で数える）</summary>
        private sealed class Budget
        {
            private readonly CompanyCalendar.Cal _cal;
            private long _n;

            public Budget(CompanyCalendar.Cal cal)
            {
                _cal = cal;
            }

            private bool Bd(long d)
            {
                _n++;
                if (_n > RecBdBudget) throw Fail.Range("カレンダーを調べる回数が多すぎます", DatesTermsErrorCodes.SearchTooWide);
                return CompanyCalendar.IsBd(_cal, d);
            }

            private long Step(long d, int direction)
            {
                long c = d;
                for (int i = 0; i < DateCore.ListLimit; i++)
                {
                    c += direction;
                    if (c < DateCore.MinOrd || c > DateCore.MaxOrd) throw Fail.Range("日付が範囲外です", DatesErrorCodes.DateOutOfRange);
                    if (Bd(c)) return c;
                }
                throw Fail.Range("3,700 日探しても営業日がありません", DatesCalendarErrorCodes.NoBusinessDayInLimit);
            }

            private static bool SameMonth(long a, long b)
            {
                Ymd p = DateCore.FromOrd(a), q = DateCore.FromOrd(b);
                return p.Year == q.Year && p.Month == q.Month;
            }

            public long Adjust(long d, long mode)
            {
                if (mode == 0 || Bd(d)) return d;
                if (mode == 1) return Step(d, 1);
                if (mode == 2) return Step(d, -1);
                if (mode == 3)
                {
                    long f = Step(d, 1);
                    return SameMonth(f, d) ? f : Step(d, -1);
                }
                long p = Step(d, -1);
                return SameMonth(p, d) ? p : Step(d, 1);
            }

            public long NthBd(int y, int m, int k)
            {
                if (k == 0) throw DateCore.InvalidError("n が 0 です", DatesErrorCodes.NotEnoughBusinessDays);
                List<long> days = CompanyCalendar.MonthDays(y, m);
                if (k < 0) days.Reverse();
                long target = Math.Abs((long)k);
                long c = 0;
                foreach (long d in days)
                {
                    if (Bd(d))
                    {
                        c++;
                        if (c == target) return d;
                    }
                }
                throw DateCore.InvalidError("その月に無い営業日です", DatesErrorCodes.NotEnoughBusinessDays);
            }
        }

        /// <summary>
        /// 規則 rule（<c>type=monthly_nth;nth=2;weekday=tue</c> など）の予定を、起点 anchor から数えて fromDate より後（<c>include=1</c> ならその日も）の
        /// n 件（1〜3700）返す。休みの日の寄せ方は規則の <c>adjust</c>。9999-12-31 までに n 件なければ !RANGE
        /// </summary>
        public static List<DateTime> RecurNext(string rule, DateTime anchor, DateTime fromDate, int n, string calendar)
        {
            try
            {
                Rule r = ParseRule(rule);
                if (n < 1) throw Fail.Invalid(null, "個数は 1 以上です", DatesTermsErrorCodes.BadCount);
                if (n > TermsUtil.ListLimit) throw Fail.Range("個数は 3700 までです", BizcoreErrorCodes.TooManyItems);
                var cal = new Budget(CompanyCalendar.ParseCalendar(calendar));
                long a = DateCore.OrdOf(anchor), f = DateCore.OrdOf(fromDate);
                long lo = Math.Max(a, f + (r.Include != 0 ? 0 : 1));
                long rawLo = Math.Max(a, lo - RecBack);
                var outl = new List<DateTime>();
                long last = 0;
                foreach (long c in Candidates(r, a, rawLo, cal))
                {
                    long adj = cal.Adjust(c, r.Adjust);
                    if (adj <= last) continue;
                    last = adj;
                    if (adj >= lo)
                    {
                        outl.Add(DateCore.DateOf(adj));
                        if (outl.Count == n) return outl;
                    }
                }
                throw Fail.Range("予定が 9999-12-31 までに足りません", DatesErrorCodes.DateOutOfRange);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsRecurNext, new object[] { rule, anchor, fromDate, n, calendar }))
            {
                throw;
            }
        }
    }
}
