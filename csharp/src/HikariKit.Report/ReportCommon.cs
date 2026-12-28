using System;
using System.Collections.Generic;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Report
{
    /// <summary>帳票の小さな共通部品</summary>
    internal static class ReportCommon
    {
        public const int KeyMax = 8;
        public const int PerPageMax = 1000;

        public static string Str(long v)
        {
            return v.ToString(System.Globalization.CultureInfo.InvariantCulture);
        }

        /// <summary>空でなく ASCII の数字だけか</summary>
        public static bool Digits(string s)
        {
            return Num.IsAsciiDigits(s);
        }

        /// <summary><c>1,2,3</c>（1 始まりの列番号）→ リスト。重複・0・形の誤りは !INVALID@what</summary>
        public static List<int> Cols(string s, string what)
        {
            var res = new List<int>();
            if (s == "") return res;
            foreach (string p in s.Split(','))
            {
                if (!Digits(p) || p.Length > 4 || int.Parse(p, System.Globalization.CultureInfo.InvariantCulture) < 1)
                    throw Fail.Invalid(what, "列番号が不正です", ReportErrorCodes.BadColumnList);
                int v = int.Parse(p, System.Globalization.CultureInfo.InvariantCulture);
                if (res.Contains(v)) throw Fail.Invalid(what, "列番号が重複しています", ReportErrorCodes.BadColumnList);
                res.Add(v);
            }
            return res;
        }

        /// <summary>全部の行の列数が同じであること（列数を返す）</summary>
        public static int Rect(IList<string[]> rows, int minw = 1)
        {
            if (rows.Count == 0) return 0;
            int w = rows[0].Length;
            foreach (string[] r in rows)
                if (r.Length != w) throw Fail.Invalid(null, "行の列数がそろっていません", ReportErrorCodes.RaggedRows);
            if (w < minw) throw Fail.Invalid(null, "列がありません", ReportErrorCodes.NoColumns);
            return w;
        }

        /// <summary>各行の「ここで切れる」段（0 は切れない・1 が最上位のキー）。先頭の行は 0</summary>
        public static List<int> Levels(IList<string[]> rows, IList<int> keys)
        {
            var res = new List<int>();
            for (int i = 0; i < rows.Count; i++)
            {
                int lv = 0;
                if (i > 0)
                    for (int j = 0; j < keys.Count; j++)
                        if (rows[i][keys[j] - 1] != rows[i - 1][keys[j] - 1])
                        {
                            lv = j + 1;
                            break;
                        }
                res.Add(lv);
            }
            return res;
        }

        public static string GetOr(Spec sp, string name, string def)
        {
            return sp.Has(name) ? sp.Get(name) : def;
        }

        /// <summary>桁そろえの前の (整数, 桁数) の列を共通の桁数にそろえる</summary>
        public static List<BigInteger> ColValues(IList<string[]> rows, int col, out int S)
        {
            var ps = new List<Dec>();
            foreach (string[] r in rows) ps.Add(Scaled.ParseDec(r[col - 1]));
            S = 0;
            foreach (Dec d in ps) if (d.Sc > S) S = d.Sc;
            var xs = new List<BigInteger>();
            foreach (Dec d in ps) xs.Add(Scaled.Rescale(d.M, d.Sc, S));
            return xs;
        }
    }
}
