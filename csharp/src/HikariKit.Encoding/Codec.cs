using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>変換表の 1 項目（1 バイトまたは 2 バイトのコード・文字の並び・印）</summary>
    internal sealed class Entry
    {
        internal int Code;
        internal int[] Cps;
        internal int Flag;

        internal Entry(int code, int[] cps, int flag)
        {
            Code = code;
            Cps = cps;
            Flag = flag;
        }
    }

    /// <summary>
    /// 1 バイト・2 バイト＋シフトの表で変換する部品（EBCDIC と利用者の変換表で共通。Python の <c>_codec.py</c> の写し）。
    /// 印は 0 往復・1 Unicode→バイトだけ・3 バイト→Unicode だけ。so・si は −1（シフトなし）か 1 バイト。
    /// </summary>
    internal sealed class Codec
    {
        internal const int SubChar = 0x3F;
        internal const int MaxTable = 100000;

        private readonly int so, si;
        private readonly bool stateful;
        private readonly Dictionary<int, int[]> sdec = new Dictionary<int, int[]>();
        private readonly Dictionary<int, int[]> ddec = new Dictionary<int, int[]>();
        private readonly Dictionary<long, long> senc = new Dictionary<long, long>();
        private readonly Dictionary<long, long> denc = new Dictionary<long, long>();
        private readonly HashSet<int> leads = new HashSet<int>();
        private readonly int maxseq;

        internal Codec(IList<Entry> sentries, IList<Entry> dentries, int so, int si)
        {
            this.so = so;
            this.si = si;
            stateful = so >= 0;
            foreach (Entry e in sentries)
            {
                if (e.Flag == 0 || e.Flag == 3) { if (!sdec.ContainsKey(e.Code)) sdec[e.Code] = e.Cps; }
                if (e.Flag == 0 || e.Flag == 1) Put(senc, e.Cps, e.Code, e.Flag);
            }
            foreach (Entry e in dentries)
            {
                if (e.Flag == 0 || e.Flag == 3) { if (!ddec.ContainsKey(e.Code)) ddec[e.Code] = e.Cps; }
                if (e.Flag == 0 || e.Flag == 1) Put(denc, e.Cps, e.Code, e.Flag);
            }
            int m = 1;
            foreach (long k in senc.Keys) m = Math.Max(m, KeyLen(k));
            foreach (long k in denc.Keys) m = Math.Max(m, KeyLen(k));
            maxseq = m;
            foreach (int c in ddec.Keys) leads.Add(c >> 8);
        }

        private static long Key(int a)
        {
            return a;
        }

        private static long Key(int a, int b)
        {
            return (1L << 50) | ((long)a << 21) | (long)b;
        }

        private static long KeyOf(int[] cps)
        {
            return cps.Length == 1 ? Key(cps[0]) : Key(cps[0], cps[1]);
        }

        private static int KeyLen(long k)
        {
            return k >= (1L << 50) ? 2 : 1;
        }

        private static void Put(Dictionary<long, long> enc, int[] cps, int code, int flag)
        {
            long key = KeyOf(cps);
            long old;
            if (!enc.TryGetValue(key, out old))
            {
                enc[key] = ((long)code << 2) | (long)flag;
                return;
            }
            int oldCode = (int)(old >> 2), oldFlag = (int)(old & 3);
            if ((flag == 0 && oldFlag != 0) || (flag == oldFlag && code < oldCode))
                enc[key] = ((long)code << 2) | (long)flag;
        }

        /// <summary>cps[i..] の先頭から変換できる最長の並び。見つかれば true（length・two=2 バイトの表か・code）</summary>
        private bool Find(int[] cps, int i, out int length, out bool two, out int code)
        {
            for (int len = maxseq >= 2 ? 2 : 1; len >= 1; len--)
            {
                if (i + len > cps.Length) continue;
                long key = len == 2 ? Key(cps[i], cps[i + 1]) : Key(cps[i]);
                long v;
                if (senc.TryGetValue(key, out v)) { length = len; two = false; code = (int)(v >> 2); return true; }
                if (denc.TryGetValue(key, out v)) { length = len; two = true; code = (int)(v >> 2); return true; }
            }
            length = 0;
            two = false;
            code = 0;
            return false;
        }

        /// <summary>変換できない最初の文字の位置（無ければ −1）</summary>
        internal int FindUnconvertible(int[] cps)
        {
            int i = 0;
            while (i < cps.Length)
            {
                int length, code;
                bool two;
                if (!Find(cps, i, out length, out two, out code)) return i;
                i += length;
            }
            return -1;
        }

        /// <summary>onError 0 エラー・1 代わりの文字（1 バイトの 3F）・2 読み飛ばす</summary>
        internal byte[] Encode(int[] cps, int onError)
        {
            var o = new List<byte>();
            bool shifted = false;
            int i = 0;
            while (i < cps.Length)
            {
                int length, code;
                bool two;
                if (!Find(cps, i, out length, out two, out code))
                {
                    if (onError == 0) throw Fail.Invalid(Num.Str(i), "不正な値です", EncodingErrorCodes.CharNotConvertible);
                    if (onError == 1)
                    {
                        if (shifted) { o.Add((byte)si); shifted = false; }
                        o.Add(SubChar);
                    }
                    i++;
                    continue;
                }
                if (!two)
                {
                    if (shifted) { o.Add((byte)si); shifted = false; }
                    o.Add((byte)code);
                }
                else
                {
                    if (stateful && !shifted) { o.Add((byte)so); shifted = true; }
                    o.Add((byte)(code >> 8));
                    o.Add((byte)(code & 0xFF));
                }
                i += length;
            }
            if (shifted) o.Add((byte)si);
            return o.ToArray();
        }

        private static void Append(StringBuilder sb, int[] cps)
        {
            foreach (int c in cps) sb.Append(CodePoints.ToStr(c));
        }

        /// <summary>onError 0 エラー・1 U+FFFD・2 読み飛ばす</summary>
        internal string Decode(byte[] d, int onError)
        {
            var sb = new StringBuilder();
            bool shifted = false;
            int i = 0, n = d.Length;
            while (i < n)
            {
                int b = d[i];
                if (stateful)
                {
                    if (!shifted && b == so) { shifted = true; i++; continue; }
                    if (b == si) { shifted = false; i++; continue; }
                }
                if (shifted || (!stateful && leads.Contains(b) && !sdec.ContainsKey(b)))
                {
                    if (i + 1 >= n)
                    {
                        i += Bad(sb, onError, i, 1);
                        continue;
                    }
                    int[] cps2;
                    if (!ddec.TryGetValue((b << 8) | d[i + 1], out cps2)) i += Bad(sb, onError, i, 2);
                    else
                    {
                        Append(sb, cps2);
                        i += 2;
                    }
                    continue;
                }
                int[] cps1;
                if (!sdec.TryGetValue(b, out cps1)) i += Bad(sb, onError, i, 1);
                else
                {
                    Append(sb, cps1);
                    i++;
                }
            }
            if (shifted && onError == 0) throw Fail.Invalid(Num.Str(n), "不正な値です", EncodingErrorCodes.BadBytes);
            return sb.ToString();
        }

        private static int Bad(StringBuilder sb, int onError, int pos, int length)
        {
            if (onError == 0) throw Fail.Invalid(Num.Str(pos), "不正な値です", EncodingErrorCodes.BadBytes);
            if (onError == 1) sb.Append('�');
            return length;
        }

        // ---------------------------------------------------------------- EBCDIC の表（EncodingTables.cs）
        private static int[] ParseCps(string tok)
        {
            string[] parts = tok.Split('+');
            var r = new int[parts.Length];
            for (int i = 0; i < parts.Length; i++) r[i] = Hex(parts[i]);
            return r;
        }

        private static int Hex(string t)
        {
            return int.Parse(t, NumberStyles.HexNumber, CultureInfo.InvariantCulture);
        }

        private static int Dec(string t)
        {
            return int.Parse(t, NumberStyles.None, CultureInfo.InvariantCulture);
        }

        /// <summary>CCSID の表（37・290・930・939・1390・1399 以外は !INVALID）</summary>
        internal static readonly int[] Ccsids = { 37, 290, 930, 939, 1390, 1399 };

        private static Dictionary<int, List<Entry>> sb_;
        private static Dictionary<int, Dictionary<int, List<Entry>>> db_;
        private static Dictionary<int, Dictionary<string, string>> cc_;
        private static readonly Dictionary<int, Codec> Cache = new Dictionary<int, Codec>();
        private static readonly object Lock = new object();

        private static void BuildEbcdic()
        {
            sb_ = new Dictionary<int, List<Entry>>();
            db_ = new Dictionary<int, Dictionary<int, List<Entry>>>();
            cc_ = new Dictionary<int, Dictionary<string, string>>();
            string kind = null;
            int num = 0;
            var deltaSeen = new HashSet<int>();
            foreach (string line in string.Concat(EbcdicData.Parts).Split('\n'))
            {
                if (line.Length == 0 || line[0] == '#') continue;
                if (line[0] == '[')
                {
                    int close = line.IndexOf(']');
                    string[] head = line.Substring(1, close - 1).Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
                    string[] rest = line.Substring(close + 1).Split(new[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
                    kind = head[0];
                    num = Dec(head[1]);
                    if (kind == "sbcs") sb_[num] = new List<Entry>();
                    else if (kind == "dbcs")
                    {
                        if (num == 930) db_[930] = new Dictionary<int, List<Entry>>();
                        else
                        {
                            var copy = new Dictionary<int, List<Entry>>();
                            foreach (KeyValuePair<int, List<Entry>> kv in db_[930]) copy[kv.Key] = new List<Entry>(kv.Value);
                            db_[1390] = copy;
                            deltaSeen = new HashSet<int>();
                        }
                    }
                    else
                    {
                        var spec = new Dictionary<string, string>();
                        foreach (string x in rest)
                        {
                            int eq = x.IndexOf('=');
                            spec[x.Substring(0, eq)] = x.Substring(eq + 1);
                        }
                        cc_[num] = spec;
                    }
                    continue;
                }
                if (kind == "sbcs")
                {
                    string[] p = line.Split(' ');
                    sb_[num].Add(new Entry(Hex(p[0]), ParseCps(p[1]), Dec(p[2])));
                    continue;
                }
                Dictionary<int, List<Entry>> m = db_[num];
                if (line[0] == '-')
                {
                    m.Remove(Hex(line.Substring(1)));
                    continue;
                }
                string[] q = line.Split(' ');
                int code = Hex(q[0]), n = Dec(q[2]), f = Dec(q[3]);
                int[] baseCps = ParseCps(q[1]);
                for (int k = 0; k < n; k++)
                {
                    int c = code + k;
                    if (num == 1390 && !deltaSeen.Contains(c))
                    {
                        deltaSeen.Add(c);
                        m[c] = new List<Entry>();
                    }
                    List<Entry> lst;
                    if (!m.TryGetValue(c, out lst)) m[c] = lst = new List<Entry>();
                    var cps = new int[baseCps.Length];
                    for (int j = 0; j < cps.Length; j++) cps[j] = baseCps[j] + k;
                    lst.Add(new Entry(c, cps, f));
                }
            }
        }

        /// <summary>CCSID の表。最初に使うときに表を読む</summary>
        internal static Codec Ebcdic(int ccsid)
        {
            if (Array.IndexOf(Ccsids, ccsid) < 0) throw Fail.Invalid(null, "CCSID が不正です", ComErrorCodes.BadEnum);
            lock (Lock)
            {
                Codec c;
                if (Cache.TryGetValue(ccsid, out c)) return c;
                if (sb_ == null) BuildEbcdic();
                Dictionary<string, string> spec = cc_[ccsid];
                string dn = spec["dbcs"];
                var dent = new List<Entry>();
                if (dn != "-")
                {
                    foreach (KeyValuePair<int, List<Entry>> kv in db_[Dec(dn)]) dent.AddRange(kv.Value);
                }
                c = new Codec(sb_[Dec(spec["sbcs"])], dent, dn != "-" ? 0x0E : -1, dn != "-" ? 0x0F : -1);
                Cache[ccsid] = c;
                return c;
            }
        }

        // ---------------------------------------------------------------- 利用者の表
        private const string HexDigits = "0123456789abcdefABCDEF";

        private static long HexTok(string tok, int n)
        {
            if (tok.Length != n) return -1;
            foreach (char c in tok) if (HexDigits.IndexOf(c) < 0) return -1;
            return Hex(tok);
        }

        private static readonly Dictionary<string, Codec> CustomCache = new Dictionary<string, Codec>();

        /// <summary>利用者の変換表を Codec にする（同じ表の読み直しを省く記憶つき）</summary>
        internal static Codec ParseCustom(string table)
        {
            lock (CustomCache)
            {
                Codec c;
                if (CustomCache.TryGetValue(table, out c)) return c;
                c = ParseCustomUncached(table);
                if (CustomCache.Count > 16) CustomCache.Clear();
                CustomCache[table] = c;
                return c;
            }
        }

        /// <summary>
        /// 書き方: <c>so=0E;si=0F;s:41=U+0041;d:4040=U+3000;d:4141=U+304B+309A|1</c>。誤りは !INVALID@table:何番目（1 始まり）
        /// </summary>
        private static Codec ParseCustomUncached(string table)
        {
            string[] items = table.Length != 0 ? table.Split(';') : new string[0];
            if (items.Length > MaxTable) throw Fail.Range("変換表の項目が多すぎます", EncodingErrorCodes.TableTooLarge);
            int so = -1, si = -1;
            bool soSet = false, siSet = false;
            var sent = new List<Entry>();
            var dent = new List<Entry>();
            var seenS = new HashSet<int>();
            var seenD = new HashSet<int>();
            for (int n = 1; n <= items.Length; n++)
            {
                string item = items[n - 1];
                string where = "table:" + Num.Str(n);
                if (item.StartsWith("so=", StringComparison.Ordinal) || item.StartsWith("si=", StringComparison.Ordinal))
                {
                    long v = HexTok(item.Substring(3), 2);
                    if (v < 0) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                    if (item[1] == 'o')
                    {
                        if (soSet) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                        so = (int)v;
                        soSet = true;
                    }
                    else
                    {
                        if (siSet) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                        si = (int)v;
                        siSet = true;
                    }
                    continue;
                }
                if (item.Length < 3 || item[1] != ':' || (item[0] != 's' && item[0] != 'd') || item.IndexOf('=') < 0)
                    throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                char kind = item[0];
                string tail = item.Substring(2);
                int eq = tail.IndexOf('=');
                string left = tail.Substring(0, eq);
                string right = tail.Substring(eq + 1);
                int flag = 0;
                int bar = right.IndexOf('|');
                if (bar >= 0)
                {
                    string fl = right.Substring(bar + 1);
                    right = right.Substring(0, bar);
                    if (fl != "0" && fl != "1" && fl != "3") throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                    flag = fl[0] - '0';
                }
                long code = HexTok(left, kind == 's' ? 2 : 4);
                if (code < 0 || !right.StartsWith("U+", StringComparison.Ordinal)) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                string[] hs = right.Substring(2).Split('+');
                var cps = new List<int>();
                foreach (string h in hs)
                {
                    long v = (h.Length >= 4 && h.Length <= 6) ? HexTok(h, h.Length) : -1;
                    if (v < 0 || v > 0x10FFFF || (v >= 0xD800 && v <= 0xDFFF)) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                    cps.Add((int)v);
                }
                if (cps.Count > 2) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                HashSet<int> seen = kind == 's' ? seenS : seenD;
                if (flag == 0 || flag == 3)
                {
                    if (seen.Contains((int)code)) throw Fail.Invalid(where, "不正な値です", EncodingErrorCodes.BadConversionTable);
                    seen.Add((int)code);
                }
                (kind == 's' ? sent : dent).Add(new Entry((int)code, cps.ToArray(), flag));
            }
            if (soSet != siSet || (soSet && so == si)) throw Fail.Invalid("table:so", "不正な値です", EncodingErrorCodes.BadConversionTable);
            var sbytes = new HashSet<int>();
            foreach (Entry e in sent) sbytes.Add(e.Code);
            if (soSet && (sbytes.Contains(so) || sbytes.Contains(si))) throw Fail.Invalid("table:so", "不正な値です", EncodingErrorCodes.BadConversionTable);
            if (!soSet)
            {
                foreach (Entry e in dent) if (sbytes.Contains(e.Code >> 8)) throw Fail.Invalid("table:lead", "不正な値です", EncodingErrorCodes.BadConversionTable);
            }
            return new Codec(sent, dent, soSet ? so : -1, soSet ? si : -1);
        }
    }
}
