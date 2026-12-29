using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesTerms;

namespace MileageTechno.HikariKit.Aggregate
{
    /// <summary>集計の共通の部品</summary>
    internal static class Common
    {
        public const int SpanMax = 36600;        // 期間の一覧・欠けた期間の補いで数える日数の上限
        public const int AgeMax = 200;
        public const int HistMax = 10000;

        /// <summary>YYYY-MM-DD（ゼロ埋め・半角）→ 通日。形の誤り・存在しない日・0000 年は !INVALID</summary>
        public static long PDate(string s)
        {
            if (s == null || s.Length != 10 || s[4] != '-' || s[7] != '-' || !Num.IsAsciiDigits(s.Substring(0, 4))
                || !Num.IsAsciiDigits(s.Substring(5, 2)) || !Num.IsAsciiDigits(s.Substring(8)))
                throw Fail.Invalid(null, "日付の形が不正です", DatesCalcErrorCodes.DateFormat);
            int y = int.Parse(s.Substring(0, 4), System.Globalization.CultureInfo.InvariantCulture);
            int m = int.Parse(s.Substring(5, 2), System.Globalization.CultureInfo.InvariantCulture);
            int d = int.Parse(s.Substring(8), System.Globalization.CultureInfo.InvariantCulture);
            if (y < 1 || m < 1 || m > 12 || d < 1 || d > DateCore.Dim(y, m)) throw Fail.Invalid(null, "存在しない日付です", ComErrorCodes.NoSuchDate);
            return DateCore.ToOrd(y, m, d);
        }

        public static List<BigInteger> ColDec(IList<string[]> rows, int c, out int S)
        {
            var ps = new List<Dec>();
            foreach (string[] r in rows)
            {
                if (r.Length <= c) throw Fail.Invalid(null, "行の列が足りません", AggregateErrorCodes.RowTooShort);
                ps.Add(Scaled.ParseDec(r[c]));
            }
            S = 0;
            var res = new List<BigInteger>();
            if (ps.Count == 0) return res;
            foreach (Dec d in ps) if (d.Sc > S) S = d.Sc;
            foreach (Dec d in ps) res.Add(Scaled.Rescale(d.M, d.Sc, S));
            return res;
        }

        public static string Str(BigInteger v)
        {
            return v.ToString(System.Globalization.CultureInfo.InvariantCulture);
        }

        public static string Str(long v)
        {
            return v.ToString(System.Globalization.CultureInfo.InvariantCulture);
        }

        public static List<string> OrderKeys(List<string> keysInOrder, string order)
        {
            var l = new List<string>(keysInOrder);
            if (order != "first") l.Sort(CodePointOrder.Compare);
            return l;
        }
    }

    /// <summary>期間の名前（aggregate.period.*）</summary>
    public static class Period
    {
        private static readonly string[] Known = { "start", "closing", "naming", "fill" };

        /// <summary>
        /// 指定を読む。年度の始まりの月 start は単位 3〜5、締め日 closing は単位 7 で必須（会社ごとに違うので既定値を持たない）。
        /// closing は 0〜31（0 と 31 は月末。dates_terms と同じ）、naming は 0（期間の終わりの月）か 1（期間の始まりの月。締め日 0〜28 だけ）
        /// </summary>
        private static int[] PeriodArgs(string spec, long unit)
        {
            Spec sp = Spec.Parse(spec, Known);
            if ((unit == 3 || unit == 4 || unit == 5) && !sp.Has("start")) throw Fail.Invalid("start", "start が必要です", BizcoreErrorCodes.SpecMissingName);
            if (unit == 7 && !sp.Has("closing")) throw Fail.Invalid("closing", "closing が必要です", BizcoreErrorCodes.SpecMissingName);
            int start = (int)sp.IntOr("start", 4, 1, 12);
            int closing = (int)sp.IntOr("closing", 31, 0, 31);
            int naming = (int)sp.IntOr("naming", 0, 0, 1);
            if (unit == 7 && naming == 1 && closing > 28) throw Fail.Invalid("naming", "naming=1 の締め日は 0〜28 です", AggregateErrorCodes.BadNamingClosing);
            int fill = (int)sp.IntOr("fill", 0, 0, 1);
            return new[] { start, closing, naming, fill };
        }

        private static long NeedUnit(long unit)
        {
            if (unit < 0 || unit > 7) throw Fail.Invalid(null, "単位は 0〜7 です", ComErrorCodes.BadEnum);
            return unit;
        }

        internal static string Label(long ord, long unit, int start, int closing, int naming)
        {
            DateTime d = DateCore.DateOf(ord);
            Ymd p = DateCore.FromOrd(ord);
            var ci = System.Globalization.CultureInfo.InvariantCulture;
            switch (unit)
            {
                case 0: return DateCore.FmtDate(ord);
                case 1: return DateCalc.IsoWeekYear(d).ToString("D4", ci) + "-W" + DateCalc.IsoWeek(d).ToString("D2", ci);
                case 2: return p.Year.ToString("D4", ci) + "-" + p.Month.ToString("D2", ci);
                case 3: return DateCalc.FiscalYear(d, start).ToString("D4", ci) + "-Q" + DateCalc.FiscalQuarter(d, start).ToString(ci);
                case 4: return DateCalc.FiscalYear(d, start).ToString("D4", ci) + "-H" + DateCalc.FiscalHalf(d, start).ToString(ci);
                case 5: return DateCalc.FiscalYear(d, start).ToString("D4", ci);
                case 6: return p.Year.ToString("D4", ci);
                default: return Terms.FiscalMonth(d, closing, naming);
            }
        }

        internal static List<string> AllLabels(long n1, long n2, long unit, int start, int closing, int naming)
        {
            if (n2 - n1 > Common.SpanMax) throw Fail.Range("期間が長すぎます", AggregateErrorCodes.PeriodTooLong);
            var seen = new HashSet<string>();
            for (long n = n1; n <= n2; n++) seen.Add(Label(n, unit, start, closing, naming));
            var l = new List<string>(seen);
            l.Sort(CodePointOrder.Compare);
            return l;
        }

        /// <summary>日付の期間の名前。unit 0 日・1 ISO 週・2 月・3 年度四半期・4 年度半期・5 年度・6 暦年・7 月度</summary>
        public static string PeriodOf(string date, long unit, string spec)
        {
            try
            {
                long d = Common.PDate(date);
                long u = NeedUnit(unit);
                int[] a = PeriodArgs(spec, u);
                return Label(d, u, a[0], a[1], a[2]);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodPeriodOf, new object[] { date, unit, spec }))
            {
                throw;
            }
        }

        /// <summary>期間の名前の一覧</summary>
        public static IList<string> ListPeriods(string fromDate, string toDate, long unit, string spec)
        {
            try
            {
                long a = Common.PDate(fromDate), b = Common.PDate(toDate);
                long u = NeedUnit(unit);
                int[] args = PeriodArgs(spec, u);
                if (a > b) throw Fail.Invalid(null, "開始が終了より後です", DatesCalcErrorCodes.PeriodReversed);
                return AllLabels(a, b, u, args[0], args[1], args[2]);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodListPeriods, new object[] { fromDate, toDate, unit, spec }))
            {
                throw;
            }
        }

        /// <summary>期間ごとの件数と合計。表は 日付・値。fill=1 で欠けた期間も 0 で出す</summary>
        public static IList<string[]> ByPeriod(IList<string[]> table, long unit, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                long u = NeedUnit(unit);
                int[] a = PeriodArgs(spec, u);
                var dates = new List<long>();
                foreach (string[] r in table)
                {
                    if (r.Length < 2) throw Fail.Invalid(null, "行の列が足りません", AggregateErrorCodes.RowTooShort);
                    dates.Add(Common.PDate(r[0]));
                }
                int S;
                List<BigInteger> xs = Common.ColDec(table, 1, out S);
                var res = new List<string[]>();
                if (table.Count == 0) return res;
                var cnt = new Dictionary<string, long>();
                var tot = new Dictionary<string, BigInteger>();
                for (int i = 0; i < dates.Count; i++)
                {
                    string lab = Label(dates[i], u, a[0], a[1], a[2]);
                    long c;
                    cnt.TryGetValue(lab, out c);
                    BigInteger t;
                    tot.TryGetValue(lab, out t);
                    cnt[lab] = c + 1;
                    tot[lab] = t + xs[i];
                }
                List<string> labs;
                if (a[3] != 0) labs = AllLabels(dates.Min(), dates.Max(), u, a[0], a[1], a[2]);
                else
                {
                    labs = new List<string>(cnt.Keys);
                    labs.Sort(CodePointOrder.Compare);
                }
                foreach (string lab in labs)
                {
                    long c = 0;
                    BigInteger t = BigInteger.Zero;
                    if (cnt.ContainsKey(lab))
                    {
                        c = cnt[lab];
                        t = tot[lab];
                    }
                    res.Add(new[] { lab, Common.Str(c), Scaled.FmtAns(t, S) });
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookPeriodByPeriod, new object[] { table, unit, spec }))
            {
                throw;
            }
        }
    }

    /// <summary>年齢階級（aggregate.age.*）</summary>
    public static class Age
    {
        private static long AgeOf(long birth, long on)
        {
            Ymd b = DateCore.FromOrd(birth), o = DateCore.FromOrd(on);
            long a = o.Year - b.Year;
            if (o.Month * 100 + o.Day < b.Month * 100 + b.Day) a -= 1;
            return a;
        }

        private static void NeedBand(long width, long openFrom)
        {
            if (width < 1 || width > 100) throw Fail.Invalid(null, "幅は 1〜100 です", AggregateErrorCodes.BadBandWidth);
            if (openFrom < 0 || openFrom > Common.AgeMax) throw Fail.Invalid(null, "まとめる年齢は 0〜200 です", AggregateErrorCodes.BadOpenFrom);
            if (openFrom > 0 && openFrom % width != 0) throw Fail.Invalid(null, "まとめる年齢は幅の倍数です", AggregateErrorCodes.BadOpenFrom);
        }

        /// <summary>年齢の階級の名前（<c>0-9</c>・まとめる年齢以上は <c>60+</c>）</summary>
        public static string AgeBand(long age, long width, long openFrom)
        {
            try
            {
                if (age < 0) throw Fail.Invalid(null, "年齢が負です", AggregateErrorCodes.AgeNegative);
                if (age > Common.AgeMax) throw Fail.Range("年齢は 200 までです", AggregateErrorCodes.AgeTooLarge);
                NeedBand(width, openFrom);
                if (openFrom > 0 && age >= openFrom) return Common.Str(openFrom) + "+";
                long lo = age / width * width;
                return Common.Str(lo) + "-" + Common.Str(lo + width - 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookAgeAgeBand, new object[] { age, width, openFrom }))
            {
                throw;
            }
        }

        /// <summary>生年月日の一覧から、基準日の年齢の階級ごとの人数（空の階級も出す）</summary>
        public static IList<string[]> ByAgeBand(IList<string> births, string asof, long width, long openFrom)
        {
            try
            {
                Scaled.NeedList(births.Count);
                long on = Common.PDate(asof);
                NeedBand(width, openFrom);
                var ds = new List<long>();
                foreach (string b in births) ds.Add(Common.PDate(b));
                if (ds.Any(d => d > on)) throw Fail.Invalid(null, "基準日より後の生年月日があります", AggregateErrorCodes.BirthAfterBaseDate);
                var res = new List<string[]>();
                if (ds.Count == 0) return res;
                var ages = ds.Select(d => AgeOf(d, on)).ToList();
                if (ages.Max() > Common.AgeMax) throw Fail.Range("年齢は 200 までです", AggregateErrorCodes.AgeTooLarge);
                var key = ages.Select(a => (openFrom > 0 && a >= openFrom) ? openFrom : a / width * width).ToList();
                long lo = key.Min(), hi = key.Max();
                var cnt = new Dictionary<long, long>();
                foreach (long k in key)
                {
                    long c;
                    cnt.TryGetValue(k, out c);
                    cnt[k] = c + 1;
                }
                long kk = lo;
                while (kk <= hi)
                {
                    string lab = (openFrom > 0 && kk >= openFrom) ? Common.Str(openFrom) + "+" : Common.Str(kk) + "-" + Common.Str(kk + width - 1);
                    long c;
                    cnt.TryGetValue(kk, out c);
                    res.Add(new[] { lab, Common.Str(c) });
                    kk += width;
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookAgeByAgeBand, new object[] { births, asof, width, openFrom }))
            {
                throw;
            }
        }
    }

    /// <summary>度数分布（aggregate.histogram.*）</summary>
    public static class Histogram
    {
        private static readonly string[] Known = { "width", "start", "right" };

        private static BigInteger ClassIndex(BigInteger x, BigInteger w, BigInteger st, long right)
        {
            BigInteger q = x - st;
            if (right == 0) return Num.FloorDiv(q, w);
            return -Num.FloorDiv(-q, w) - 1;
        }

        /// <summary>度数分布。spec は <c>width=階級の幅[;start=起点][;right=0|1]</c>。行は [下限, 上限, 件数]</summary>
        public static IList<string[]> Bins(IList<string> values, string spec)
        {
            try
            {
                int S;
                var xs = Scaled.ParseDlist(values, out S);
                Spec sp = Spec.Parse(spec, Known, new[] { "width" });
                Dec wd = Scaled.SDec(sp, "width");
                Dec sd = sp.Has("start") ? Scaled.SDec(sp, "start") : new Dec(BigInteger.Zero, 0);
                long right = sp.IntOr("right", 0, 0, 1);
                if (wd.M.Sign <= 0) throw Fail.Invalid("width", "階級の幅は正です", AggregateErrorCodes.BadClassWidth);
                var res = new List<string[]>();
                if (xs.Count == 0) return res;
                int sh = Math.Max(S, Math.Max(wd.Sc, sd.Sc));
                var xs2 = Scaled.Realign(xs, S, sh);
                BigInteger w = Scaled.Rescale(wd.M, wd.Sc, sh);
                BigInteger st = Scaled.Rescale(sd.M, sd.Sc, sh);
                var ks = xs2.Select(x => ClassIndex(x, w, st, right)).ToList();
                BigInteger k0 = ks.Min(), k1 = ks.Max();
                if (k1 - k0 + 1 > Common.HistMax) throw Fail.Range("階級が多すぎます", AggregateErrorCodes.TooManyClasses);
                var cnt = new Dictionary<BigInteger, long>();
                foreach (BigInteger k in ks)
                {
                    long c;
                    cnt.TryGetValue(k, out c);
                    cnt[k] = c + 1;
                }
                for (BigInteger k = k0; k <= k1; k += 1)
                {
                    BigInteger lo = st + k * w;
                    long c;
                    cnt.TryGetValue(k, out c);
                    res.Add(new[] { Scaled.FmtAns(lo, sh), Scaled.FmtAns(lo + w, sh), Common.Str(c) });
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookHistogramBins, new object[] { values, spec }))
            {
                throw;
            }
        }

        /// <summary>1 つの値の階級 <c>[下限, 上限]</c></summary>
        public static IList<string> ClassOf(string value, string width, string start, long right)
        {
            try
            {
                Dec v = Scaled.ParseDec(value);
                Dec wd = Scaled.ParseDec(width);
                Dec sd = Scaled.ParseDec(start);
                if (right < 0 || right > 1) throw Fail.Invalid(null, "right は 0 か 1 です", ComErrorCodes.BadEnum);
                if (wd.M.Sign <= 0) throw Fail.Invalid(null, "階級の幅は正です", AggregateErrorCodes.BadClassWidth);
                int sh = Math.Max(v.Sc, Math.Max(wd.Sc, sd.Sc));
                BigInteger x = Scaled.Rescale(v.M, v.Sc, sh);
                BigInteger w = Scaled.Rescale(wd.M, wd.Sc, sh);
                BigInteger st = Scaled.Rescale(sd.M, sd.Sc, sh);
                BigInteger k = ClassIndex(x, w, st, right);
                BigInteger lo = st + k * w;
                return new List<string> { Scaled.FmtAns(lo, sh), Scaled.FmtAns(lo + w, sh) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookHistogramClassOf, new object[] { value, width, start, right }))
            {
                throw;
            }
        }
    }

    /// <summary>クロス集計（aggregate.cross.*）</summary>
    public static class Cross
    {
        private static readonly string[] Known = { "agg", "order", "total", "label" };

        /// <summary>クロス集計。表は 行のキー・列のキー・値。spec は <c>agg=sum|count;order=first|asc;total=0|1;label=合計</c></summary>
        public static IList<string[]> Crosstab(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Spec sp = Spec.Parse(spec, Known);
                string agg = sp.Has("agg") ? sp.Get("agg") : "sum";
                string order = sp.Has("order") ? sp.Get("order") : "first";
                long total = sp.IntOr("total", 0, 0, 1);
                string label = sp.Has("label") ? sp.Get("label") : "合計";
                if (agg != "sum" && agg != "count") throw Fail.Invalid("agg", "agg は sum か count です", AggregateErrorCodes.BadAgg);
                if (order != "first" && order != "asc") throw Fail.Invalid("order", "order は first か asc です", AggregateErrorCodes.BadOrder);
                foreach (string[] r in table)
                    if (r.Length < (agg == "sum" ? 3 : 2)) throw Fail.Invalid(null, "行の列が足りません", AggregateErrorCodes.RowTooShort);
                int S;
                List<BigInteger> xs;
                if (agg == "sum") xs = Common.ColDec(table, 2, out S);
                else
                {
                    xs = new List<BigInteger>();
                    for (int i = 0; i < table.Count; i++) xs.Add(BigInteger.Zero);
                    S = 0;
                }
                var res = new List<string[]>();
                if (table.Count == 0) return res;
                var rk = new List<string>();
                var ckl = new List<string>();
                var rseen = new HashSet<string>();
                var cseen = new HashSet<string>();
                foreach (string[] r in table)
                {
                    if (rseen.Add(r[0])) rk.Add(r[0]);
                    if (cseen.Add(r[1])) ckl.Add(r[1]);
                }
                List<string> rkeys = Common.OrderKeys(rk, order);
                List<string> ckeys = Common.OrderKeys(ckl, order);
                var cell = new Dictionary<string, BigInteger>();
                for (int i = 0; i < table.Count; i++)
                {
                    string key = table[i][0] + "\u0000" + table[i][1];
                    BigInteger c;
                    cell.TryGetValue(key, out c);
                    cell[key] = c + (agg == "sum" ? xs[i] : BigInteger.One);
                }
                Func<BigInteger, string> f = v => agg == "sum" ? Scaled.FmtAns(v, S) : Common.Str(Scaled.Ck(v));
                var header = new List<string> { "" };
                header.AddRange(ckeys);
                if (total != 0) header.Add(label);
                res.Add(header.ToArray());
                var coltot = new BigInteger[ckeys.Count];
                BigInteger grand = BigInteger.Zero;
                foreach (string rkey in rkeys)
                {
                    var line = new List<string> { rkey };
                    BigInteger rt = BigInteger.Zero;
                    for (int j = 0; j < ckeys.Count; j++)
                    {
                        BigInteger v;
                        cell.TryGetValue(rkey + "\u0000" + ckeys[j], out v);
                        line.Add(f(v));
                        rt += v;
                        coltot[j] += v;
                    }
                    grand += rt;
                    if (total != 0) line.Add(f(rt));
                    res.Add(line.ToArray());
                }
                if (total != 0)
                {
                    var last = new List<string> { label };
                    foreach (BigInteger v in coltot) last.Add(f(v));
                    last.Add(f(grand));
                    res.Add(last.ToArray());
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookCrossCrosstab, new object[] { table, spec }))
            {
                throw;
            }
        }
    }

    /// <summary>キーごとの集計（aggregate.group.*）</summary>
    public static class Group
    {
        private static readonly string[] Known = { "order", "digits", "mode" };

        /// <summary>キーごとの 件数・合計・最小・最大・平均。表は キー・値。spec は <c>order=first|asc;digits=0〜9;mode=0〜3</c></summary>
        public static IList<string[]> GroupBy(IList<string[]> table, string spec)
        {
            try
            {
                Scaled.NeedRows(table.Count);
                Spec sp = Spec.Parse(spec, Known);
                string order = sp.Has("order") ? sp.Get("order") : "first";
                int d = (int)sp.IntOr("digits", 2, 0, Scaled.DigFrac);
                int m = (int)sp.IntOr("mode", 1, 0, 3);
                if (order != "first" && order != "asc") throw Fail.Invalid("order", "order は first か asc です", AggregateErrorCodes.BadOrder);
                int S;
                var xs = Common.ColDec(table, 1, out S);
                var res = new List<string[]>();
                if (table.Count == 0) return res;
                var keys = new List<string>();
                var g = new Dictionary<string, List<BigInteger>>();
                for (int i = 0; i < table.Count; i++)
                {
                    List<BigInteger> l;
                    if (!g.TryGetValue(table[i][0], out l))
                    {
                        l = new List<BigInteger>();
                        g[table[i][0]] = l;
                        keys.Add(table[i][0]);
                    }
                    l.Add(xs[i]);
                }
                foreach (string key in Common.OrderKeys(keys, order))
                {
                    List<BigInteger> v = g[key];
                    BigInteger t = BigInteger.Zero;
                    foreach (BigInteger x in v) t += x;
                    res.Add(new[] { key, Common.Str((long)v.Count), Scaled.FmtAns(t, S), Scaled.FmtDec(v.Min(), S), Scaled.FmtDec(v.Max(), S),
                        Scaled.FmtDec(Scaled.ScaledDiv(t, v.Count, S, d, m), d) });
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, AggregateErrorCodes.LookGroupGroupBy, new object[] { table, spec }))
            {
                throw;
            }
        }
    }
}
