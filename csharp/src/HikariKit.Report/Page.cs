using System;
using System.Collections.Generic;
using System.Linq;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Report
{
    /// <summary>改ページ（report.page.*）</summary>
    public static class Page
    {
        private static readonly string[] PageKnown = { "head", "keep", "newpage" };

        private static IList<string> Kinds(IList<string> ks)
        {
            foreach (string k in ks)
                if (!(k == "D" || k == "G" || (CodePoints.Length(k) == 2 && k[0] == 'S' && k[1] >= '1' && k[1] <= '8')))
                    throw Fail.Invalid(null, "行の種類が不正です", ReportErrorCodes.BadRowKind);
            return ks;
        }

        private static List<int> PageStarts(IList<string> kinds, long perPage, Spec sp)
        {
            long head = sp.IntOr("head", 0, 0, ReportCommon.PerPageMax);
            long keep = sp.IntOr("keep", 1, 0, 1);
            long newpage = sp.IntOr("newpage", 0, 0, ReportCommon.KeyMax);
            long cap = perPage - head;
            if (cap < 1) throw Fail.Invalid("head", "見出しの行数が 1 ページの行数以上です", ReportErrorCodes.HeadTooLarge);
            int n = kinds.Count;
            var starts = new List<int>();
            if (n == 0) return starts;
            int pageStart = 0;
            starts.Add(0);
            bool forced = false;
            for (int i = 0; i < n; i++)
            {
                if (i > pageStart)
                {
                    int cnt = i - pageStart;
                    bool newp = false;
                    int j = 0;
                    if (forced)
                    {
                        newp = true;
                        j = i;
                    }
                    else if (cnt >= cap)
                    {
                        newp = true;
                        j = i;
                        if (keep == 1 && kinds[i] != "D")
                        {
                            int t = i;
                            while (t > pageStart + 1 && kinds[t] != "D") t--;
                            if (kinds[t] == "D") j = t;
                        }
                    }
                    if (newp)
                    {
                        starts.Add(j);
                        pageStart = j;
                    }
                }
                string k = kinds[i];
                forced = newpage > 0 && k[0] == 'S' && (k[1] - '0') <= newpage;
            }
            return starts;
        }

        private static long PerPage(long v)
        {
            if (v < 1) throw Fail.Invalid(null, "1 ページの行数は 1 以上です", ReportErrorCodes.PerPageTooSmall);
            if (v > ReportCommon.PerPageMax) throw Fail.Range("1 ページの行数は 1000 までです", ReportErrorCodes.PerPageTooLarge);
            return v;
        }

        /// <summary>改ページの行（1 始まり）。kinds は行の種類（D・S1〜S8・G）</summary>
        public static IList<long> Breaks(IList<string> kinds, long perPage, string spec)
        {
            try
            {
                Scaled.NeedList(kinds.Count);
                IList<string> ks = Kinds(kinds);
                long pp = PerPage(perPage);
                Spec sp = Spec.Parse(spec, PageKnown);
                return PageStarts(ks, pp, sp).Select(s => (long)(s + 1)).ToList();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookPageBreaks, new object[] { kinds, perPage, spec }))
            {
                throw;
            }
        }

        /// <summary>各行のページ番号（1 始まり）</summary>
        public static IList<long> Numbers(IList<string> kinds, long perPage, string spec)
        {
            try
            {
                Scaled.NeedList(kinds.Count);
                IList<string> ks = Kinds(kinds);
                long pp = PerPage(perPage);
                Spec sp = Spec.Parse(spec, PageKnown);
                List<int> starts = PageStarts(ks, pp, sp);
                var res = new List<long>();
                int pg = 0, nxt = 0;
                for (int i = 0; i < ks.Count; i++)
                {
                    while (nxt < starts.Count && starts[nxt] <= i)
                    {
                        pg++;
                        nxt++;
                    }
                    res.Add(pg);
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookPageNumbers, new object[] { kinds, perPage, spec }))
            {
                throw;
            }
        }

        /// <summary>ページごとの繰越（ページ番号・前ページからの繰越・このページの計・次ページへの繰越）</summary>
        public static IList<string[]> Carry(IList<string> amounts, IList<long> pages)
        {
            try
            {
                Scaled.NeedList(amounts.Count);
                Scaled.NeedList(pages.Count);
                var res = new List<string[]>();
                if (amounts.Count != pages.Count) throw Fail.Invalid(null, "件数が違います", ReportErrorCodes.CountMismatch);
                if (pages.Count == 0) return res;
                bool bad = pages[0] != 1;
                for (int i = 0; i + 1 < pages.Count && !bad; i++)
                {
                    long diff = pages[i + 1] - pages[i];
                    if (diff != 0 && diff != 1) bad = true;
                }
                if (bad) throw Fail.Invalid(null, "ページ番号は 1 から 0 か 1 ずつ増えます", ReportErrorCodes.BadPageNumbers);
                var parsed = new List<Dec?>();
                foreach (string a in amounts) parsed.Add(a != "" ? (Dec?)Scaled.ParseDec(a) : null);
                int S = 0;
                foreach (Dec? p in parsed) if (p.HasValue && p.Value.Sc > S) S = p.Value.Sc;
                var xs = new List<BigInteger>();
                foreach (Dec? p in parsed) xs.Add(p.HasValue ? Scaled.Rescale(p.Value.M, p.Value.Sc, S) : BigInteger.Zero);
                int npage = (int)pages[pages.Count - 1];
                var tot = new BigInteger[npage + 1];
                for (int i = 0; i < pages.Count; i++) tot[(int)pages[i]] += xs[i];
                BigInteger cin = BigInteger.Zero;
                for (int p = 1; p <= npage; p++)
                {
                    BigInteger cout = cin + tot[p];
                    res.Add(new[] { ReportCommon.Str(p), Scaled.FmtAns(cin, S), Scaled.FmtAns(tot[p], S), Scaled.FmtAns(cout, S) });
                    cin = cout;
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReportErrorCodes.LookPageCarry, new object[] { amounts, pages }))
            {
                throw;
            }
        }
    }
}
