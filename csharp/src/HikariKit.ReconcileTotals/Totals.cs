using System;
using System.Collections.Generic;
using System.Globalization;
using System.Numerics;
using System.Security.Cryptography;
using System.Text;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Migrate;

namespace MileageTechno.HikariKit.ReconcileTotals
{
    /// <summary>
    /// 移行の前後の照合: ハッシュ（SHA-256 ベース）・合計（小数も正確に）・コントロールトータル・突き合わせ（関数 id <c>reconcile_totals.total.*</c>）。
    /// 合計は桁の多い小数なので <see cref="BigInteger"/> で持つ。
    /// </summary>
    public static class Totals
    {
        private static readonly UTF8Encoding Utf8 = new UTF8Encoding(false);

        private static byte[] Sha256(byte[] b)
        {
            using (SHA256 h = SHA256.Create()) return h.ComputeHash(b);
        }

        private static string S(int n)
        {
            return n.ToString(CultureInfo.InvariantCulture);
        }

        private static string Hex(byte[] b, int count)
        {
            var sb = new StringBuilder(count * 2);
            for (int i = 0; i < count; i++) sb.Append(b[i].ToString("x2", CultureInfo.InvariantCulture));
            return sb.ToString();
        }

        private static void Append(List<byte> to, byte[] b)
        {
            to.AddRange(b);
        }

        /// <summary>セルの符号化: UTF-8 のバイト数 ':' UTF-8 のバイト列</summary>
        private static byte[] Enc(string c)
        {
            byte[] b = Utf8.GetBytes(c);
            byte[] len = Encoding.ASCII.GetBytes(S(b.Length) + ":");
            var r = new byte[len.Length + b.Length];
            Buffer.BlockCopy(len, 0, r, 0, len.Length);
            Buffer.BlockCopy(b, 0, r, len.Length, b.Length);
            return r;
        }

        /// <summary>列のセル 1 つのダイジェスト（32 バイト）</summary>
        private static byte[] CellDigest(string c)
        {
            byte[] e = Enc(c);
            var r = new byte[e.Length + 1];
            r[0] = (byte)'C';
            Buffer.BlockCopy(e, 0, r, 1, e.Length);
            return Sha256(r);
        }

        private static byte[] RowDigest(IList<string> cells)
        {
            var buf = new List<byte>();
            buf.Add((byte)'R');
            Append(buf, Encoding.ASCII.GetBytes(S(cells.Count) + ";"));
            foreach (string c in cells) Append(buf, Enc(c));
            return Sha256(buf.ToArray());
        }

        /// <summary>
        /// 順序によらないハッシュ: 各ダイジェストの先頭 16 バイト（ビッグエンディアン）を 128 ビットの整数として足し、2^128 で割った余りを 32 桁の 16 進にする
        /// </summary>
        private static string SetHash(IEnumerable<byte[]> digests)
        {
            ulong hi = 0, lo = 0;
            foreach (byte[] d in digests)
            {
                ulong h = 0, l = 0;
                for (int i = 0; i < 8; i++) h = (h << 8) | d[i];
                for (int i = 8; i < 16; i++) l = (l << 8) | d[i];
                ulong nl = unchecked(lo + l);
                ulong carry = nl < lo ? 1UL : 0UL;
                lo = nl;
                hi = unchecked(hi + h + carry);
            }
            return hi.ToString("x16", CultureInfo.InvariantCulture) + lo.ToString("x16", CultureInfo.InvariantCulture);
        }

        /// <summary>順序つきのハッシュ: ダイジェストを順に並べて SHA-256 にかけ、先頭 16 バイトを 32 桁の 16 進にする</summary>
        private static string OrderedHash(IList<byte[]> digests)
        {
            using (SHA256 h = SHA256.Create())
            {
                foreach (byte[] d in digests) h.TransformBlock(d, 0, d.Length, null, 0);
                h.TransformFinalBlock(new byte[0], 0, 0);
                return Hex(h.Hash, 16);
            }
        }

        private static string NormCell(string c, bool trim, bool num)
        {
            if (trim) c = MigrateCore.Strip(c);
            if (num)
            {
                if (MigrateCore.Strip(c).Length == 0) return "";
                DecNum d = MigrateCore.ReadNumber(c, 2);
                return MigrateCore.FmtDec(d.V, d.S);
            }
            return c;
        }

        private static List<string> ColNorm(List<NumberedRow> rows, int col, bool trim, bool num)
        {
            var output = new List<string>();
            foreach (NumberedRow r in rows)
            {
                try
                {
                    output.Add(NormCell(MigrateCore.Cell(r.Row, col), trim, num));
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    throw MigrateCore.At(e, S(r.Index));
                }
            }
            return output;
        }

        private static void ColOpts(string options, out bool header, out bool trim, out bool num)
        {
            Spec o = MigrateCore.ParseOpts(options, new[] { "header", "trim", "num" });
            header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
            trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
            num = MigrateCore.OptInt(o, "num", 0, 1, 0) != 0;
        }

        private sealed class RowOpts
        {
            public bool Header, Trim;
            public List<int> Num;
            public List<int> Cols;
        }

        private static RowOpts ReadRowOpts(string options, string[] allowed)
        {
            Spec o = MigrateCore.ParseOpts(options, allowed);
            var r = new RowOpts();
            r.Header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
            r.Trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
            r.Num = MigrateCore.OptCols(o, "num", MigrateCore.MaxCols) ?? new List<int>();
            r.Cols = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols);
            return r;
        }

        private static readonly string[] RowAllowed = { "header", "trim", "num", "cols" };

        /// <summary>選んだ列（無ければ全列。幅は表の最大の幅）のセルを整える。num は選んだ列の何番目か</summary>
        private static List<string> RowCells(string[] row, List<int> cols, int ncolsAll, bool trim, List<int> num, int ri)
        {
            List<int> cs = cols;
            if (cs == null)
            {
                cs = new List<int>();
                for (int c = 1; c <= ncolsAll; c++) cs.Add(c);
            }
            var output = new List<string>();
            for (int p = 1; p <= cs.Count; p++)
            {
                int c = cs[p - 1];
                try
                {
                    output.Add(NormCell(MigrateCore.Cell(row, c), trim, num.Contains(p)));
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    throw MigrateCore.At(e, S(ri) + ":" + S(c));
                }
            }
            return output;
        }

        private static List<byte[]> Digests(IList<string[]> table, bool h, bool t, List<int> num, List<int> cols)
        {
            List<NumberedRow> rows = MigrateCore.DataRows(table, h);
            int w = MigrateCore.Width(table);
            var output = new List<byte[]>();
            foreach (NumberedRow r in rows) output.Add(RowDigest(RowCells(r.Row, cols, w, t, num, r.Index)));
            return output;
        }

        private static List<DecNum> ReadColNums(List<NumberedRow> rows, int col, int blankMode)
        {
            var vals = new List<DecNum>();
            foreach (NumberedRow r in rows)
            {
                string c = MigrateCore.Cell(r.Row, col);
                if (MigrateCore.Strip(c).Length == 0)
                {
                    if (blankMode == 1) throw Fail.Invalid(S(r.Index), "不正な値です", ReconcileTotalsErrorCodes.BlankNumber);
                    continue;
                }
                try
                {
                    vals.Add(MigrateCore.ReadNumber(c, 0));
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    throw MigrateCore.At(e, S(r.Index));
                }
            }
            return vals;
        }

        private static readonly string[] CtKinds = { "sum", "hash", "ordhash", "nonblank", "blank", "distinct" };

        private sealed class CtItem
        {
            public int Col;
            public string Kind;
        }

        private static List<CtItem> ParseCtSpec(string spec, out string tk)
        {
            Spec o = MigrateCore.ParseOpts(spec, new[] { "cols", "table" });
            var items = new List<CtItem>();
            if (o.Has("cols"))
            {
                string[] parts = o.Get("cols").Split(',');
                if (parts.Length > MigrateCore.MaxCols) throw Fail.Invalid("cols", "cols", ReconcileTotalsErrorCodes.BadControlSpec);
                foreach (string p in parts)
                {
                    int colon = p.IndexOf(':');
                    string c = colon >= 0 ? p.Substring(0, colon) : p;
                    string k = colon >= 0 ? p.Substring(colon + 1) : "";
                    if (!MigrateCore.IsDig(c) || c.Length > 4 || c[0] == '0' || int.Parse(c, CultureInfo.InvariantCulture) > MigrateCore.MaxCols
                        || Array.IndexOf(CtKinds, k) < 0)
                        throw Fail.Invalid("cols", "cols", ReconcileTotalsErrorCodes.BadControlSpec);
                    items.Add(new CtItem { Col = int.Parse(c, CultureInfo.InvariantCulture), Kind = k });
                }
            }
            tk = o.Get("table");
            if (tk != null && tk != "hash" && tk != "ordhash") throw Fail.Invalid("table", "table", ReconcileTotalsErrorCodes.BadControlSpec);
            return items;
        }

        private sealed class TotKey
        {
            public BigInteger Col;
            public string Kind;
            public string Id;
        }

        private static TotKey MakeKey(string[] r)
        {
            BigInteger col = BigInteger.Parse(r[0], CultureInfo.InvariantCulture);   // 呼ぶ前に r[0] が数字だけと確かめてある
            string cs = col.ToString(CultureInfo.InvariantCulture);
            return new TotKey { Col = col, Kind = r[1], Id = cs + "|" + r[1] };
        }

        private static int CompareTotKeys(TotKey a, TotKey b)
        {
            int c = a.Col.CompareTo(b.Col);
            return c != 0 ? c : MigrateCore.CompareCp(a.Kind, b.Kind);
        }

        /// <summary>SHA-256 を 16 進で出す（UTF-8）</summary>
        public static string Sha256Hex(string t)
        {
            MigrateCore.SurrogateFree(t);
            return Hex(Sha256(Utf8.GetBytes(t)), 32);
        }

        /// <summary>列のハッシュ（行の順によらない）</summary>
        public static string ColumnHash(IList<string[]> table, int col, string options)
        {
            try
            {
                MigrateCore.NeedCol(col);
                bool h, t, n;
                ColOpts(options, out h, out t, out n);
                List<string> vals = ColNorm(MigrateCore.DataRows(table, h), col, t, n);
                var ds = new List<byte[]>();
                foreach (string v in vals) ds.Add(CellDigest(v));
                return SetHash(ds);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnHash, new object[] { table, col, options }))
            {
                throw;
            }
        }

        /// <summary>列のハッシュ（行の順を含む）</summary>
        public static string ColumnHashOrdered(IList<string[]> table, int col, string options)
        {
            try
            {
                MigrateCore.NeedCol(col);
                bool h, t, n;
                ColOpts(options, out h, out t, out n);
                List<string> vals = ColNorm(MigrateCore.DataRows(table, h), col, t, n);
                var ds = new List<byte[]>();
                foreach (string v in vals) ds.Add(CellDigest(v));
                return OrderedHash(ds);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnHashOrdered, new object[] { table, col, options }))
            {
                throw;
            }
        }

        /// <summary>1 行のハッシュ</summary>
        public static string RowHash(IList<string> cells, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "trim", "num" });
                bool t = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                List<int> num = MigrateCore.OptCols(o, "num", MigrateCore.MaxCols) ?? new List<int>();
                if (cells.Count > MigrateCore.MaxCols) throw Fail.Range("範囲の外です", ReconcileTotalsErrorCodes.RowTooWide);
                var row = new string[cells.Count];
                cells.CopyTo(row, 0);
                return Hex(RowDigest(RowCells(row, null, row.Length, t, num, 1)), 16);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalRowHash, new object[] { cells, options }))
            {
                throw;
            }
        }

        /// <summary>表のハッシュ（行の順によらない）</summary>
        public static string TableHash(IList<string[]> table, string options)
        {
            try
            {
                RowOpts o = ReadRowOpts(options, RowAllowed);
                return SetHash(Digests(table, o.Header, o.Trim, o.Num, o.Cols));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalTableHash, new object[] { table, options }))
            {
                throw;
            }
        }

        /// <summary>表のハッシュ（行の順を含む）</summary>
        public static string TableHashOrdered(IList<string[]> table, string options)
        {
            try
            {
                RowOpts o = ReadRowOpts(options, RowAllowed);
                return OrderedHash(Digests(table, o.Header, o.Trim, o.Num, o.Cols));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalTableHashOrdered, new object[] { table, options }))
            {
                throw;
            }
        }

        /// <summary>列の合計（小数も正確に）</summary>
        public static string ColumnSum(IList<string[]> table, int col, string options)
        {
            try
            {
                MigrateCore.NeedCol(col);
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "blank" });
                bool h = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                int b = (int)MigrateCore.OptInt(o, "blank", 0, 1, 0);
                DecNum t = MigrateCore.SumScaled(ReadColNums(MigrateCore.DataRows(table, h), col, b));
                return MigrateCore.FmtDec(t.V, t.S);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalColumnSum, new object[] { table, col, options }))
            {
                throw;
            }
        }

        private sealed class Group
        {
            public int Count;
            public List<DecNum> Vals = new List<DecNum>();
        }

        /// <summary>キーごとの件数と合計（キー|件数|合計。キーの順）</summary>
        public static List<string[]> GroupTotals(IList<string[]> table, int kcol, int vcol, string options)
        {
            try
            {
                MigrateCore.NeedCol(kcol);
                MigrateCore.NeedCol(vcol);
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "trim" });
                bool h = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool tr = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                List<NumberedRow> rows = MigrateCore.DataRows(table, h);
                var groups = new Dictionary<string, Group>(StringComparer.Ordinal);
                int sc = 0;
                foreach (NumberedRow r in rows)
                {
                    string k = MigrateCore.Cell(r.Row, kcol);
                    if (tr) k = MigrateCore.Strip(k);
                    Group g;
                    if (!groups.TryGetValue(k, out g)) groups[k] = g = new Group();
                    g.Count++;
                    string c = MigrateCore.Cell(r.Row, vcol);
                    if (MigrateCore.Strip(c).Length != 0)
                    {
                        DecNum v;
                        try
                        {
                            v = MigrateCore.ReadNumber(c, 0);
                        }
                        catch (Exception e) when (MigrateCore.IsCaught(e))
                        {
                            throw MigrateCore.At(e, S(r.Index));
                        }
                        g.Vals.Add(v);
                        if (v.S > sc) sc = v.S;
                    }
                }
                if (sc > MigrateCore.MaxScaleSum) throw Fail.Range("範囲の外です", MigrateErrorCodes.ScaleTooLarge);
                var output = new List<string[]>();
                foreach (string k in MigrateCore.SortedCp(groups.Keys))
                {
                    Group g = groups[k];
                    var vs = new List<DecNum>(g.Vals);
                    vs.Add(new DecNum(BigInteger.Zero, sc));
                    DecNum tot = MigrateCore.SumScaled(vs);
                    output.Add(new[] { k, S(g.Count), MigrateCore.FmtDec(tot.V, sc) });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalGroupTotals, new object[] { table, kcol, vcol, options }))
            {
                throw;
            }
        }

        /// <summary>コントロールトータル（件数・合計・ハッシュ）を出す。列|種類|値</summary>
        public static List<string[]> ControlTotals(IList<string[]> table, string spec, string options)
        {
            try
            {
                string tk;
                List<CtItem> items = ParseCtSpec(spec, out tk);
                RowOpts ro = ReadRowOpts(options, new[] { "header", "trim", "num" });
                List<NumberedRow> rows = MigrateCore.DataRows(table, ro.Header);
                var output = new List<string[]>();
                output.Add(new[] { "0", "rows", S(rows.Count) });
                foreach (CtItem it in items)
                {
                    int col = it.Col;
                    string k = it.Kind;
                    if (k == "sum")
                    {
                        DecNum ts = MigrateCore.SumScaled(ReadColNums(rows, col, 0));
                        output.Add(new[] { S(col), k, MigrateCore.FmtDec(ts.V, ts.S) });
                        continue;
                    }
                    List<string> vals = ColNorm(rows, col, ro.Trim, ro.Num.Contains(col));
                    if (k == "hash" || k == "ordhash")
                    {
                        var ds = new List<byte[]>();
                        foreach (string v in vals) ds.Add(CellDigest(v));
                        output.Add(new[] { S(col), k, k == "hash" ? SetHash(ds) : OrderedHash(ds) });
                    }
                    else if (k == "nonblank" || k == "blank")
                    {
                        int n = 0;
                        foreach (string v in vals) if ((MigrateCore.Strip(v).Length != 0) == (k == "nonblank")) n++;
                        output.Add(new[] { S(col), k, S(n) });
                    }
                    else
                    {
                        var set = new HashSet<string>(StringComparer.Ordinal);
                        foreach (string v in vals) if (MigrateCore.Strip(v).Length != 0) set.Add(v);
                        output.Add(new[] { S(col), k, S(set.Count) });
                    }
                }
                if (tk != null)
                {
                    List<byte[]> ds = Digests(table, ro.Header, ro.Trim, ro.Num, null);
                    output.Add(new[] { "0", "table" + tk, tk == "hash" ? SetHash(ds) : OrderedHash(ds) });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalControlTotals, new object[] { table, spec, options }))
            {
                throw;
            }
        }

        /// <summary>移行の前後のコントロールトータルを突き合わせる（列|種類|前|後|判定）。表は 列|種類|値 の 3 列</summary>
        public static List<string[]> CompareTotals(IList<string[]> a, IList<string[]> b)
        {
            try
            {
                var all = new List<string[]>(a);
                all.AddRange(b);
                foreach (string[] r in all) if (r.Length != 3) throw Fail.Shape();
                foreach (string[] r in all) if (!MigrateCore.IsDig(r[0])) throw Fail.Invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BadTotalColumn);
                var da = new Dictionary<string, string>(StringComparer.Ordinal);
                var db = new Dictionary<string, string>(StringComparer.Ordinal);
                var keys = new Dictionary<string, TotKey>(StringComparer.Ordinal);
                foreach (string[] r in a)
                {
                    TotKey k = MakeKey(r);
                    da[k.Id] = r[2];
                    keys[k.Id] = k;
                }
                foreach (string[] r in b)
                {
                    TotKey k = MakeKey(r);
                    db[k.Id] = r[2];
                    keys[k.Id] = k;
                }
                var sorted = new List<TotKey>(keys.Values);
                sorted.Sort(CompareTotKeys);
                var output = new List<string[]>();
                foreach (TotKey k in sorted)
                {
                    string x, y;
                    bool ina = da.TryGetValue(k.Id, out x), inb = db.TryGetValue(k.Id, out y);
                    string cs = k.Col.ToString(CultureInfo.InvariantCulture);
                    if (ina && inb)
                    {
                        y = db[k.Id];
                        bool same = x == y;
                        if (!same && k.Kind == "sum")
                        {
                            try
                            {
                                same = MigrateCore.DecCmp(MigrateCore.ReadNumber(x), MigrateCore.ReadNumber(y)) == 0;
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                same = false;
                            }
                        }
                        output.Add(new[] { cs, k.Kind, x, y, same ? "OK" : "NG" });
                    }
                    else if (ina) output.Add(new[] { cs, k.Kind, x, "", "前のみ" });
                    else output.Add(new[] { cs, k.Kind, "", db[k.Id], "後のみ" });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalCompareTotals, new object[] { a, b }))
            {
                throw;
            }
        }

        private sealed class HashRow
        {
            public int I;
            public string Hex;
        }

        private static List<HashRow> RowHashes(IList<string[]> table, bool header, List<int> cols, bool trim, List<int> num)
        {
            int w = MigrateCore.Width(table);
            var output = new List<HashRow>();
            foreach (NumberedRow r in MigrateCore.DataRows(table, header))
                output.Add(new HashRow { I = r.Index, Hex = Hex(RowDigest(RowCells(r.Row, cols, w, trim, num, r.Index)), 16) });
            return output;
        }

        /// <summary>移行の前後で、相手のない行を特定する（前後|行|ハッシュ）</summary>
        public static List<string[]> UnmatchedRows(IList<string[]> before, IList<string[]> after, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "trim", "num", "cols", "cols_b" });
                bool h = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool t = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                List<int> num = MigrateCore.OptCols(o, "num", MigrateCore.MaxCols) ?? new List<int>();
                List<int> ca = MigrateCore.OptCols(o, "cols", MigrateCore.MaxCols);
                List<int> cb = MigrateCore.OptCols(o, "cols_b", MigrateCore.MaxCols) ?? ca;
                List<HashRow> da = RowHashes(before, h, ca, t, num);
                List<HashRow> db = RowHashes(after, h, cb, t, num);
                Comparison<HashRow> cmp = (p, q) =>
                {
                    int c = string.CompareOrdinal(p.Hex, q.Hex);
                    return c != 0 ? c : p.I.CompareTo(q.I);
                };
                da.Sort(cmp);
                db.Sort(cmp);
                int i = 0, j = 0;
                var ua = new List<HashRow>();
                var ub = new List<HashRow>();
                while (i < da.Count && j < db.Count)
                {
                    int c = string.CompareOrdinal(da[i].Hex, db[j].Hex);
                    if (c == 0)
                    {
                        i++;
                        j++;
                    }
                    else if (c < 0)
                    {
                        ua.Add(da[i]);
                        i++;
                    }
                    else
                    {
                        ub.Add(db[j]);
                        j++;
                    }
                }
                for (; i < da.Count; i++) ua.Add(da[i]);
                for (; j < db.Count; j++) ub.Add(db[j]);
                ua.Sort((p, q) => p.I.CompareTo(q.I));
                ub.Sort((p, q) => p.I.CompareTo(q.I));
                var output = new List<string[]>();
                foreach (HashRow r in ua) output.Add(new[] { "前", S(r.I), r.Hex });
                foreach (HashRow r in ub) output.Add(new[] { "後", S(r.I), r.Hex });
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalUnmatchedRows, new object[] { before, after, options }))
            {
                throw;
            }
        }

        /// <summary>行を n 行ずつの区間に分けてハッシュを出す（違う所を絞る）。先頭の行|最後の行|ハッシュ</summary>
        public static List<string[]> BlockHashes(IList<string[]> table, int size, string options)
        {
            try
            {
                if (size < 1) throw Fail.Invalid(null, "不正な値です", ReconcileTotalsErrorCodes.BadBlockSize);
                if (size > MigrateCore.MaxLen * 10) throw Fail.Range("範囲の外です", ReconcileTotalsErrorCodes.BlockSizeTooLarge);
                RowOpts o = ReadRowOpts(options, RowAllowed);
                List<NumberedRow> rows = MigrateCore.DataRows(table, o.Header);
                int w = MigrateCore.Width(table);
                var output = new List<string[]>();
                for (int s = 0; s < rows.Count; s += size)
                {
                    int end = (int)Math.Min((long)s + size, rows.Count);
                    var ds = new List<byte[]>();
                    for (int x = s; x < end; x++) ds.Add(RowDigest(RowCells(rows[x].Row, o.Cols, w, o.Trim, o.Num, rows[x].Index)));
                    output.Add(new[] { S(rows[s].Index), S(rows[end - 1].Index), OrderedHash(ds) });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ReconcileTotalsErrorCodes.LookTotalBlockHashes, new object[] { table, size, options }))
            {
                throw;
            }
        }
    }
}
