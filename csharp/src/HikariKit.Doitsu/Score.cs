using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text;
using MileageTechno.HikariKit.Nayose;

namespace MileageTechno.HikariKit.Doitsu
{
    /// <summary>2 件の似ている度合いの点数。仕様は 説明書_同一判定モジュール.md。浮動小数点は使わない。</summary>
    public static class Score
    {
        internal static readonly string[] Kinds = { "exact", "company", "person", "kana", "address", "phone", "postal", "similar" };

        internal const int MaxFields = 100;
        internal const int MaxBlocks = 10;
        internal const int MaxWeight = 1000;
        internal const int MaxBlockLen = 20;
        internal const int MaxPairsLimit = 10000000;
        internal const int DefaultThreshold = 80;
        internal const int DefaultMaxPairs = 1000000;

        internal static HikariKitDoitsuException Bad(string msg, string errorCode = null)
        {
            return new HikariKitDoitsuException(msg, errorCode);
        }

        /// <summary>fields・block の 1 項目</summary>
        internal sealed class Fld
        {
            public int Col;
            public string Kind;
            public int Num;
        }

        internal sealed class Spec
        {
            public readonly List<Fld> Fields = new List<Fld>();
            public readonly List<Fld> Block = new List<Fld>();
            public int Threshold = DefaultThreshold;
            public int MaxPairs = DefaultMaxPairs;
        }

        /// <summary>s が [1-9][0-9]{0,maxDigits-1} なら値を返す。違えば -1</summary>
        private static int ParseUint(string s, int maxDigits)
        {
            if (s.Length == 0 || s.Length > maxDigits || s[0] < '1' || s[0] > '9') return -1;
            long v = 0;
            foreach (char c in s)
            {
                if (c < '0' || c > '9') return -1;
                v = v * 10 + (c - '0');
            }
            return (int)v;
        }

        /// <summary>列:種類:数 を読む</summary>
        private static Fld ParseFld(string x, int maxNumDigits, int limit)
        {
            string[] p = x.Split(':');
            if (p.Length != 3) return null;
            int col = ParseUint(p[0], 9);
            int num = ParseUint(p[2], maxNumDigits);
            if (col < 0 || num < 0 || num > limit || Array.IndexOf(Kinds, p[1]) < 0) return null;
            return new Fld { Col = col, Kind = p[1], Num = num };
        }

        internal static Spec ParseSpec(string spec, params string[] allowed)
        {
            if (spec == null) throw Bad("spec が null です", DoitsuErrorCodes.SpecSyntax);
            var seen = new Dictionary<string, string>();
            foreach (string part in spec.Split(';'))
            {
                int i = part.IndexOf('=');
                if (i < 0) throw Bad("spec は 名前=値 を ; でつなぐ", DoitsuErrorCodes.SpecSyntax);
                string name = part.Substring(0, i);
                if (Array.IndexOf(allowed, name) < 0 || seen.ContainsKey(name)) throw Bad("spec の名前が不正です: " + name, DoitsuErrorCodes.BadSpecName);
                seen[name] = part.Substring(i + 1);
            }
            if (!seen.ContainsKey("fields")) throw Bad("spec に fields がありません", DoitsuErrorCodes.MissingFields);
            var s = new Spec();
            foreach (string x in seen["fields"].Split(','))
            {
                Fld f = ParseFld(x, 4, MaxWeight);
                if (f == null) throw Bad("fields は 列:種類:重み を , でつなぐ", DoitsuErrorCodes.BadFields);
                s.Fields.Add(f);
            }
            if (s.Fields.Count > MaxFields) throw Bad("fields が多すぎます", DoitsuErrorCodes.TooManyFields);
            string v;
            if (seen.TryGetValue("threshold", out v))
            {
                int t = ParseUint(v, 3);
                if (t < 1 || t > 100) throw Bad("threshold は 1〜100", DoitsuErrorCodes.BadThreshold);
                s.Threshold = t;
            }
            if (seen.TryGetValue("block", out v))
            {
                foreach (string x in v.Split(','))
                {
                    Fld f = ParseFld(x, 2, MaxBlockLen);
                    if (f == null) throw Bad("block は 列:種類:長さ を , でつなぐ", DoitsuErrorCodes.BadBlock);
                    s.Block.Add(f);
                }
                if (s.Block.Count > MaxBlocks) throw Bad("block が多すぎます", DoitsuErrorCodes.TooManyBlocks);
            }
            if (seen.TryGetValue("max_pairs", out v))
            {
                int m = ParseUint(v, 8);
                if (m < 1 || m > MaxPairsLimit) throw Bad("max_pairs は 1〜10000000", DoitsuErrorCodes.BadMaxPairs);
                s.MaxPairs = m;
            }
            return s;
        }

        internal static string Cell(IReadOnlyList<string> row, int col)
        {
            return col <= row.Count ? (row[col - 1] ?? "") : "";
        }

        private static string Digits(string s)
        {
            var sb = new StringBuilder();
            foreach (char ch in s)
            {
                char c = ch;
                if (c >= '０' && c <= '９') c = (char)(c - 0xFEE0);
                if (c >= '0' && c <= '9') sb.Append(c);
            }
            return sb.ToString();
        }

        /// <summary>種類に応じた正規化。空の文字列は「比べない」。</summary>
        internal static string Normalize(string kind, string v)
        {
            switch (kind)
            {
                case "exact":
                    return v;
                case "company":
                    return Nayose.Nayose.NormalizeCompany(v, Nayose.Nayose.Standard, Nayose.Nayose.CorpRemove);
                case "person":
                    return Nayose.Nayose.NormalizePerson(v, Nayose.Nayose.Standard);
                case "kana":
                    return Nayose.Nayose.NormalizeKana(v, Nayose.Nayose.Loose);
                case "address":
                    return Nayose.Nayose.NormalizeAddress(v, Nayose.Nayose.Standard);
                case "similar":
                    return Nayose.Nayose.NormalizeText(v, Nayose.Nayose.Standard);
            }
            string d = Digits(v);
            if (kind == "phone")
            {
                int k = 0;
                while (k < v.Length && (v[k] == ' ' || v[k] == '　')) k++;
                if (k < v.Length && (v[k] == '+' || v[k] == '＋') && d.StartsWith("81", StringComparison.Ordinal)) d = "0" + d.Substring(2);
                return d;
            }
            return d.Length == 7 ? d : "";
        }

        /// <summary>文字列をコードポイントの並びにする（対になっていないサロゲートはそのまま 1 つと数える）</summary>
        internal static int[] CodePoints(string s)
        {
            var l = new List<int>(s.Length);
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (char.IsHighSurrogate(c) && i + 1 < s.Length && char.IsLowSurrogate(s[i + 1]))
                {
                    l.Add(char.ConvertToUtf32(c, s[i + 1]));
                    i++;
                }
                else
                {
                    l.Add(c);
                }
            }
            return l.ToArray();
        }

        /// <summary>レーベンシュタイン距離（コードポイント単位・O(n·m) の時間・O(min(n, m)) の領域）</summary>
        internal static int Lev(int[] a, int[] b)
        {
            if (a.Length < b.Length)
            {
                int[] t = a;
                a = b;
                b = t;
            }
            int[] prev = new int[b.Length + 1];
            int[] cur = new int[b.Length + 1];
            for (int j = 0; j <= b.Length; j++) prev[j] = j;
            for (int i = 1; i <= a.Length; i++)
            {
                cur[0] = i;
                for (int j = 1; j <= b.Length; j++)
                {
                    int cost = a[i - 1] == b[j - 1] ? 0 : 1;
                    int v = prev[j] + 1;
                    if (cur[j - 1] + 1 < v) v = cur[j - 1] + 1;
                    if (prev[j - 1] + cost < v) v = prev[j - 1] + cost;
                    cur[j] = v;
                }
                int[] tmp = prev;
                prev = cur;
                cur = tmp;
            }
            return prev[b.Length];
        }

        private static int Similar(int[] a, int[] b)
        {
            int n = Math.Max(a.Length, b.Length);
            return 100 * (n - Lev(a, b)) / n;
        }

        private static int FirstDigit(int[] s)
        {
            for (int i = 0; i < s.Length; i++)
            {
                if (s[i] >= '0' && s[i] <= '9') return i;
            }
            return s.Length;
        }

        private static int[] Slice(int[] a, int from, int to)
        {
            var r = new int[to - from];
            Array.Copy(a, from, r, 0, r.Length);
            return r;
        }

        private static bool Same(int[] a, int[] b)
        {
            return a.Length == b.Length && a.SequenceEqual(b);
        }

        /// <summary>正規化ずみの空でない 2 つの値の点（0〜100）</summary>
        internal static int Points(string kind, string sa, string sb, int[] a, int[] b)
        {
            switch (kind)
            {
                case "exact":
                    return string.Equals(sa, sb, StringComparison.Ordinal) ? 100 : 0;
                case "phone":
                    if (sa == sb) return 100;
                    return sa.Length >= 4 && sb.Length >= 4 && string.CompareOrdinal(sa, sa.Length - 4, sb, sb.Length - 4, 4) == 0 ? 30 : 0;
                case "postal":
                    if (sa == sb) return 100;
                    return string.CompareOrdinal(sa, 0, sb, 0, 3) == 0 ? 30 : 0;
                case "address":
                    {
                        if (sa == sb) return 100;
                        int da = FirstDigit(a);
                        int db = FirstDigit(b);
                        bool noA = da == a.Length;
                        bool noB = db == b.Length;
                        if ((noA && noB) || Same(Slice(a, da, a.Length), Slice(b, db, b.Length))) return Similar(a, b);
                        return Same(Slice(a, 0, da), Slice(b, 0, db)) ? 50 : 0;
                    }
                default:
                    return Similar(a, b);
            }
        }

        /// <summary>1 件ぶんの正規化ずみの値（fields の順）</summary>
        internal sealed class NormRow
        {
            public readonly string[] S;
            public readonly int[][] Cp;

            public NormRow(IReadOnlyList<string> row, List<Fld> fields)
            {
                S = new string[fields.Count];
                Cp = new int[fields.Count][];
                for (int i = 0; i < S.Length; i++)
                {
                    Fld f = fields[i];
                    S[i] = Normalize(f.Kind, Cell(row, f.Col));
                    Cp[i] = CodePoints(S[i]);
                }
            }
        }

        /// <summary>点数を返す。per に項目ごとの点（比べなかった項目は -1）</summary>
        internal static int ScoreOf(NormRow a, NormRow b, List<Fld> fields, int[] per)
        {
            long total = 0;
            long wsum = 0;
            for (int i = 0; i < per.Length; i++)
            {
                if (a.S[i].Length == 0 || b.S[i].Length == 0)
                {
                    per[i] = -1;
                    continue;
                }
                Fld f = fields[i];
                int p = Points(f.Kind, a.S[i], b.S[i], a.Cp[i], b.Cp[i]);
                per[i] = p;
                total += (long)p * f.Num;
                wsum += f.Num;
            }
            return wsum == 0 ? 0 : (int)(total / wsum);
        }

        internal static string Detail(IList<int> columns, IList<int?> points)
        {
            var sb = new StringBuilder();
            for (int i = 0; i < columns.Count; i++)
            {
                if (i > 0) sb.Append(',');
                sb.Append(columns[i].ToString(CultureInfo.InvariantCulture)).Append(':');
                sb.Append(points[i].HasValue ? points[i].Value.ToString(CultureInfo.InvariantCulture) : "-");
            }
            return sb.ToString();
        }

        internal static string Detail(List<Fld> fields, int[] per)
        {
            var cols = new List<int>();
            var pts = new List<int?>();
            for (int i = 0; i < per.Length; i++)
            {
                cols.Add(fields[i].Col);
                pts.Add(per[i] < 0 ? (int?)null : per[i]);
            }
            return Detail(cols, pts);
        }

        /// <summary>
        /// 1 件 <paramref name="a" />・<paramref name="b" />（文字列の並び）を spec（<c>fields=列:種類:重み,…</c>）で比べる。
        /// 足りない列は空として扱う。spec が不正なら <see cref="HikariKitDoitsuException" />。
        /// </summary>
        public static PairScore Pair(IReadOnlyList<string> a, IReadOnlyList<string> b, string spec)
        {
            try
            {
                if (a == null) throw new ArgumentNullException(nameof(a));
                if (b == null) throw new ArgumentNullException(nameof(b));
                Spec sp = ParseSpec(spec, "fields");
                int[] per = new int[sp.Fields.Count];
                int s = ScoreOf(new NormRow(a, sp.Fields), new NormRow(b, sp.Fields), sp.Fields, per);
                var cols = new List<int>();
                var pts = new List<int?>();
                for (int i = 0; i < per.Length; i++)
                {
                    cols.Add(sp.Fields[i].Col);
                    pts.Add(per[i] < 0 ? (int?)null : per[i]);
                }
                return new PairScore(s, cols, pts);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DoitsuErrorCodes.LookScorePair, new object[] { a, b, spec }))
            {
                throw;
            }
        }
    }
}
