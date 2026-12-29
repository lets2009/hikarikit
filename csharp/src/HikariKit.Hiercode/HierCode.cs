using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Tree;

namespace MileageTechno.HikariKit.Hiercode
{
    /// <summary>階層コード（hiercode.code.*）。コードの定義は spec（widths・sep・pad・chars）</summary>
    public static class HierCode
    {
        private static readonly string[] Seps = { "", "-", ".", "/", "_", ":" };
        private static readonly string[] HcKnown = { "widths", "sep", "pad", "chars" };
        private const int LevelMax = 8;
        private const int WidthMax = 6;
        private const int TotalMax = 24;
        private const string Alnum = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

        private sealed class Cfg
        {
            public int[] W;
            public string Sep;
            public int Pad;
            public bool Alnum;
            public int K;
        }

        private static Cfg MakeCfg(string spec)
        {
            Spec sp = Spec.Parse(spec, HcKnown, new[] { "widths" });
            var c = new Cfg();
            string[] ws = sp.Str("widths").Split(',');
            foreach (string w in ws)
                if (!(w.Length == 1 && w[0] >= '0' && w[0] <= '9')) throw Fail.Invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BadWidths);
            if (ws.Length > LevelMax) throw Fail.Invalid("widths", "widths の書き方が不正です", HiercodeErrorCodes.BadWidths);
            c.W = new int[ws.Length];
            int total = 0, mn = int.MaxValue, mx = int.MinValue;
            for (int i = 0; i < ws.Length; i++)
            {
                c.W[i] = ws[i][0] - '0';
                total += c.W[i];
                mn = Math.Min(mn, c.W[i]);
                mx = Math.Max(mx, c.W[i]);
            }
            if (mn < 1 || mx > WidthMax || total > TotalMax) throw Fail.Invalid("widths", "widths の範囲が不正です", HiercodeErrorCodes.BadWidths);
            c.Sep = sp.Has("sep") ? sp.Get("sep") : "";
            if (Array.IndexOf(Seps, c.Sep) < 0) throw Fail.Invalid("sep", "sep が不正です", HiercodeErrorCodes.BadSep);
            c.Pad = (int)sp.IntOr("pad", 0, 0, 1);
            string ch = sp.Has("chars") ? sp.Get("chars") : "digit";
            if (ch != "digit" && ch != "alnum") throw Fail.Invalid("chars", "chars は digit か alnum です", HiercodeErrorCodes.BadChars);
            c.Alnum = ch == "alnum";
            c.K = c.W.Length;
            return c;
        }

        private static bool OkSeg(string s, int w, Cfg c)
        {
            if (CodePoints.Length(s) != w) return false;
            foreach (char ch in s)
            {
                if (c.Alnum)
                {
                    if (Alnum.IndexOf(ch) < 0) return false;
                }
                else if (!(ch >= '0' && ch <= '9')) return false;
            }
            return true;
        }

        private static string Zeros(int w)
        {
            return new string('0', w);
        }

        /// <summary>コード → 段ごとの文字列のリスト。誤りは !INVALID</summary>
        private static List<string> ParseCode(string code, Cfg c)
        {
            if (code == "") throw Fail.Invalid(null, "コードが空です", HiercodeErrorCodes.CodeEmpty);
            var parts = new List<string>();
            if (c.Sep != "")
            {
                parts.AddRange(code.Split(new[] { c.Sep }, StringSplitOptions.None));
            }
            else
            {
                int n = CodePoints.Length(code);
                int tot = 0;
                var cuts = new List<int>();
                foreach (int w in c.W)
                {
                    tot += w;
                    cuts.Add(tot);
                }
                int L;
                if (c.Pad == 1)
                {
                    if (n != tot) throw Fail.Invalid(null, "コードの長さが不正です", HiercodeErrorCodes.BadCodeLength);
                    L = c.K;
                }
                else
                {
                    if (!cuts.Contains(n)) throw Fail.Invalid(null, "コードの長さが不正です", HiercodeErrorCodes.BadCodeLength);
                    L = cuts.IndexOf(n) + 1;
                }
                // n がコードポイントの数と一致するとき、各段の文字は ASCII の英数字か、後の検査で !INVALID になる文字だけ
                int[] cps = CodePoints.ToArray(code);
                int pos = 0;
                for (int i = 0; i < L; i++)
                {
                    parts.Add(CodePoints.FromArray(cps, pos, c.W[i]));
                    pos += c.W[i];
                }
            }
            if (c.Pad == 1)
            {
                if (parts.Count != c.K) throw Fail.Invalid(null, "段の数が不正です", HiercodeErrorCodes.BadLevelCount);
            }
            else if (parts.Count > c.K) throw Fail.Invalid(null, "段の数が不正です", HiercodeErrorCodes.BadLevelCount);
            for (int i = 0; i < parts.Count; i++)
                if (!OkSeg(parts[i], c.W[i], c)) throw Fail.Invalid(null, "段の書き方が不正です", HiercodeErrorCodes.BadSegment);
            var segs = new List<string>(parts);
            if (c.Pad == 1)
                while (segs.Count > 0 && segs[segs.Count - 1] == Zeros(c.W[segs.Count - 1])) segs.RemoveAt(segs.Count - 1);
            if (segs.Count == 0) throw Fail.Invalid(null, "コードが全部 0 です", HiercodeErrorCodes.ZeroSegment);
            for (int i = 0; i < segs.Count; i++)
                if (segs[i] == Zeros(c.W[i])) throw Fail.Invalid(null, "段が 0 です", HiercodeErrorCodes.ZeroSegment);
            return segs;
        }

        private static string FmtCode(IList<string> segs, Cfg c)
        {
            var parts = new List<string>(segs);
            if (c.Pad == 1)
                for (int i = parts.Count; i < c.K; i++) parts.Add(Zeros(c.W[i]));
            return string.Join(c.Sep, parts);
        }

        private static List<string> Take(IList<string> segs, int n)
        {
            var r = new List<string>();
            for (int i = 0; i < n; i++) r.Add(segs[i]);
            return r;
        }

        private static long SegVal(string s, Cfg c)
        {
            long v = 0;
            foreach (char ch in s) v = v * (c.Alnum ? 36 : 10) + (c.Alnum ? Alnum.IndexOf(ch) : ch - '0');
            return v;
        }

        private static string SegStr(long v, int w, Cfg c)
        {
            string s;
            if (c.Alnum)
            {
                var digs = new StringBuilder();
                long x = v;
                while (x != 0)
                {
                    digs.Insert(0, Alnum[(int)(x % 36)]);
                    x /= 36;
                }
                s = digs.ToString();
            }
            else s = v.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (s.Length > w) throw Fail.Range("段の桁数に入りません", HiercodeErrorCodes.SegmentOverflow);
            return s.PadLeft(w, '0');
        }

        /// <summary>段のリストの比べ（Python のリストの比べ）</summary>
        private static int CompareSegs(List<string> a, List<string> b)
        {
            int n = Math.Min(a.Count, b.Count);
            for (int i = 0; i < n; i++)
            {
                int c = CodePointOrder.Compare(a[i], b[i]);
                if (c != 0) return c;
            }
            return a.Count.CompareTo(b.Count);
        }

        /// <summary>コードの書き方が合っているか（書き方の誤りは false。spec の誤りは例外）</summary>
        public static bool Validate(string code, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                try
                {
                    ParseCode(code, c);
                    return true;
                }
                catch (HikariKitException)   // ParseCode の誤りはすべて !INVALID（場所なし）
                {
                    return false;
                }
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeValidate, new object[] { code, spec }))
            {
                throw;
            }
        }

        /// <summary>段の数</summary>
        public static int Level(string code, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                return ParseCode(code, c).Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeLevel, new object[] { code, spec }))
            {
                throw;
            }
        }

        /// <summary>段ごとの文字列</summary>
        public static IList<string> Segments(string code, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                return ParseCode(code, c);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeSegments, new object[] { code, spec }))
            {
                throw;
            }
        }

        /// <summary>段からコードを組み立てる</summary>
        public static string Join(IList<string> segments, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                Scaled.NeedList(segments.Count);
                if (segments.Count == 0 || segments.Count > c.K) throw Fail.Invalid(null, "段の数が不正です", HiercodeErrorCodes.BadLevelCount);
                for (int i = 0; i < segments.Count; i++)
                    if (!OkSeg(segments[i], c.W[i], c) || segments[i] == Zeros(c.W[i])) throw Fail.Invalid(null, "段の書き方が不正です", HiercodeErrorCodes.BadSegment);
                return FmtCode(segments, c);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeJoin, new object[] { segments, spec }))
            {
                throw;
            }
        }

        /// <summary>親のコード（根なら null）</summary>
        public static string Parent(string code, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                List<string> segs = ParseCode(code, c);
                if (segs.Count == 1) return null;
                return FmtCode(Take(segs, segs.Count - 1), c);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeParent, new object[] { code, spec }))
            {
                throw;
            }
        }

        /// <summary>祖先のコード（親から根の順）</summary>
        public static IList<string> Ancestors(string code, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                List<string> segs = ParseCode(code, c);
                var res = new List<string>();
                for (int k = segs.Count - 1; k >= 1; k--) res.Add(FmtCode(Take(segs, k), c));
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeAncestors, new object[] { code, spec }))
            {
                throw;
            }
        }

        /// <summary>a は b の祖先か</summary>
        public static bool IsAncestor(string a, string b, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                List<string> sa = ParseCode(a, c), sb = ParseCode(b, c);
                if (!(sa.Count < sb.Count)) return false;
                for (int i = 0; i < sa.Count; i++) if (sa[i] != sb[i]) return false;
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeIsAncestor, new object[] { a, b, spec }))
            {
                throw;
            }
        }

        /// <summary>段の順に並べる（同じなら入力の順）</summary>
        public static IList<string> Sort(IList<string> codes, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                Scaled.NeedList(codes.Count);
                var keyed = new List<KeyValuePair<List<string>, int>>();
                for (int i = 0; i < codes.Count; i++) keyed.Add(new KeyValuePair<List<string>, int>(ParseCode(codes[i], c), i));
                keyed.Sort((x, y) => { int r = CompareSegs(x.Key, y.Key); return r != 0 ? r : x.Value.CompareTo(y.Value); });
                var res = new List<string>();
                foreach (var kv in keyed) res.Add(codes[kv.Value]);
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeSort, new object[] { codes, spec }))
            {
                throw;
            }
        }

        /// <summary>コードの一覧を 子|親 の表にする</summary>
        public static IList<string[]> ToTable(IList<string> codes, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                Scaled.NeedList(codes.Count);
                var res = new List<string[]>();
                foreach (string x in codes)
                {
                    List<string> segs = ParseCode(x, c);
                    res.Add(new[] { x, segs.Count > 1 ? FmtCode(Take(segs, segs.Count - 1), c) : "" });
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeToTable, new object[] { codes, spec }))
            {
                throw;
            }
        }

        /// <summary>親子の表（子|親|…）にコードを振る</summary>
        public static IList<string[]> FromTable(IList<string[]> table, string spec)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                Scaled.NeedRows(table.Count);
                Loaded t = TreeLoad.Load(table);
                var res = new List<string[]>();
                var sk = new List<string>();
                var sn = new List<int>();
                var sp = new List<List<string>>();
                for (int i = t.Roots.Count - 1; i >= 0; i--)
                {
                    sk.Add(t.Roots[i]);
                    sn.Add(i + 1);
                    sp.Add(new List<string>());
                }
                while (sk.Count > 0)
                {
                    int top = sk.Count - 1;
                    string k = sk[top];
                    int no = sn[top];
                    List<string> psegs = sp[top];
                    sk.RemoveAt(top);
                    sn.RemoveAt(top);
                    sp.RemoveAt(top);
                    int L = psegs.Count + 1;
                    if (L > c.K) throw Fail.Range("段の数が多すぎます", HiercodeErrorCodes.TooManyLevels);
                    var segs = new List<string>(psegs) { SegStr(no, c.W[L - 1], c) };
                    res.Add(new[] { k, FmtCode(segs, c) });
                    List<string> ch = t.Kids[k];
                    for (int i = ch.Count - 1; i >= 0; i--)
                    {
                        sk.Add(ch[i]);
                        sn.Add(i + 1);
                        sp.Add(segs);
                    }
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeFromTable, new object[] { table, spec }))
            {
                throw;
            }
        }

        /// <summary>parent（空なら最上段）の下の、次の兄弟のコード。fill 0: いちばん大きい番号の次・1: 空いている最小の番号</summary>
        public static string NextSibling(IList<string> codes, string parent, string spec, long fill)
        {
            try
            {
                Cfg c = MakeCfg(spec);
                if (fill < 0 || fill > 1) throw Fail.Invalid(null, "fill は 0 か 1 です", ComErrorCodes.BadEnum);
                Scaled.NeedList(codes.Count);
                var cs = new List<List<string>>();
                foreach (string x in codes) cs.Add(ParseCode(x, c));
                List<string> psegs = parent == "" ? new List<string>() : ParseCode(parent, c);
                int L = psegs.Count + 1;
                if (L > c.K) throw Fail.Range("段の数が多すぎます", HiercodeErrorCodes.TooManyLevels);
                var used = new HashSet<long>();
                foreach (List<string> s in cs)
                {
                    if (s.Count != L) continue;
                    bool same = true;
                    for (int i = 0; i < L - 1; i++) if (s[i] != psegs[i]) same = false;
                    if (same) used.Add(SegVal(s[s.Count - 1], c));
                }
                long v;
                if (fill == 0)
                {
                    long mx = 0;
                    foreach (long u in used) if (u > mx) mx = u;
                    v = mx + 1;
                }
                else
                {
                    v = 1;
                    while (used.Contains(v)) v++;
                }
                var segs = new List<string>(psegs) { SegStr(v, c.W[L - 1], c) };
                return FmtCode(segs, c);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, HiercodeErrorCodes.LookCodeNextSibling, new object[] { codes, parent, spec, fill }))
            {
                throw;
            }
        }
    }
}
