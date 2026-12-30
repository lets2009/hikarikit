using System;
using System.Collections.Generic;
using System.Text;
using MileageTechno.HikariKit.Nayose;

namespace MileageTechno.HikariKit.Tsugo
{
    /// <summary>2 つの表の突合。仕様は 説明書_突合モジュール.md。浮動小数点は使わない。</summary>
    public static class Match
    {
        private static readonly string[] Statuses = { "MATCH", "DIFF", "LEFT", "RIGHT", "BAD" };

        private enum Kind { Text, Amount, Date, Number }

        private sealed class Cmp
        {
            public int Left;
            public int Right;
            public Kind Kind;
            public long Tol;
        }

        private sealed class Spec
        {
            public readonly List<int[]> Keys = new List<int[]>();
            public readonly List<Cmp> Cmps = new List<Cmp>();
            public int Norm;
            public bool Best;
        }

        private static HikariKitTsugoException Bad(string msg, string errorCode = null)
        {
            return new HikariKitTsugoException(msg, errorCode);
        }

        /// <summary>数字だけ（ASCII）で、先頭に 0 を付けない（allowZero なら「0」だけは可）。maxDigits 桁まで。</summary>
        private static bool ReadNumber(string v, int maxDigits, bool allowZero, out long value)
        {
            value = 0;
            if (v.Length == 0) return false;
            if (v[0] == '0')
            {
                return allowZero && v.Length == 1;
            }
            if (v.Length > maxDigits) return false;
            foreach (char c in v)
            {
                if (c < '0' || c > '9') return false;
                value = value * 10 + (c - '0');
            }
            return true;
        }

        private static bool ReadCols(string s, out int left, out int right)
        {
            left = 0;
            right = 0;
            int i = s.IndexOf(':');
            if (i < 0) return false;
            long a, b;
            if (!ReadNumber(s.Substring(0, i), 9, false, out a) || !ReadNumber(s.Substring(i + 1), 9, false, out b)) return false;
            left = (int)a;
            right = (int)b;
            return true;
        }

        private static Spec ParseSpec(string spec)
        {
            var seen = new Dictionary<string, string>();
            foreach (string part in spec.Split(';'))
            {
                int i = part.IndexOf('=');
                if (i < 0) throw Bad("spec は 名前=値 を ; でつなぐ", TsugoErrorCodes.SpecSyntax);
                string name = part.Substring(0, i);
                if (!(name == "key" || name == "cmp" || name == "norm" || name == "match") || seen.ContainsKey(name))
                    throw Bad("spec の名前が不正です: " + name, TsugoErrorCodes.BadSpecName);
                seen[name] = part.Substring(i + 1);
            }
            if (!seen.ContainsKey("key")) throw Bad("spec に key がありません", TsugoErrorCodes.MissingKey);
            var s = new Spec();
            foreach (string x in seen["key"].Split(','))
            {
                int l, r;
                if (!ReadCols(x, out l, out r)) throw Bad("key の列の組が不正です", TsugoErrorCodes.BadKey);
                s.Keys.Add(new[] { l, r });
            }
            if (seen.ContainsKey("cmp"))
            {
                foreach (string x in seen["cmp"].Split(','))
                {
                    string[] f = x.Split(':');
                    long tol;
                    if (f.Length != 4 || !ReadNumber(f[3], 18, true, out tol)) throw Bad("cmp の項目が不正です", TsugoErrorCodes.BadCmp);
                    Kind kind;
                    switch (f[2])
                    {
                        case "text": kind = Kind.Text; break;
                        case "amount": kind = Kind.Amount; break;
                        case "date": kind = Kind.Date; break;
                        case "number": kind = Kind.Number; break;
                        default: throw Bad("cmp の種類が不正です", TsugoErrorCodes.BadCmp);
                    }
                    int l, r;
                    if (!ReadCols(f[0] + ":" + f[1], out l, out r)) throw Bad("cmp の列の組が不正です", TsugoErrorCodes.BadCmp);
                    if ((kind == Kind.Text || kind == Kind.Number) && tol != 0) throw Bad("text・number の許容は 0", TsugoErrorCodes.BadCmp);
                    s.Cmps.Add(new Cmp { Left = l, Right = r, Kind = kind, Tol = tol });
                }
            }
            if (seen.ContainsKey("norm"))
            {
                long nv;
                if (!ReadNumber(seen["norm"], 3, true, out nv) || nv > 255) throw Bad("norm は 0〜255", TsugoErrorCodes.BadNorm);
                s.Norm = (int)nv;
            }
            string match = seen.ContainsKey("match") ? seen["match"] : "order";
            if (match != "order" && match != "best") throw Bad("match は order か best", TsugoErrorCodes.BadMatchMode);
            s.Best = match == "best";
            return s;
        }

        /// <summary>整数（-?ASCII の数字 1〜18 桁）に読めれば true</summary>
        private static bool ReadInt(string s, out long value)
        {
            value = 0;
            int i = 0;
            bool neg = false;
            if (s.Length > 0 && s[0] == '-')
            {
                neg = true;
                i = 1;
            }
            int digits = s.Length - i;
            if (digits < 1 || digits > 18) return false;
            for (; i < s.Length; i++)
            {
                char c = s[i];
                if (c < '0' || c > '9') return false;
                value = value * 10 + (c - '0');
            }
            if (neg) value = -value;
            return true;
        }

        /// <summary>暦の日付 → 通し日数（整数だけ。グレゴリオ暦）。</summary>
        private static long DaysFromCivil(long y, int m, int d)
        {
            if (m <= 2) y -= 1;
            long era = y / 400;
            long yoe = y - era * 400;
            long doy = (153L * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1;
            long doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
            return era * 146097 + doe - 719468;
        }

        /// <summary>YYYY-MM-DD（ASCII の数字。暦として正しいもの。年は 0001〜9999）→ 通し日数。読めなければ false。</summary>
        private static bool ReadDate(string s, out long days)
        {
            days = 0;
            if (s.Length != 10 || s[4] != '-' || s[7] != '-') return false;
            for (int i = 0; i < 10; i++)
            {
                if (i == 4 || i == 7) continue;
                if (s[i] < '0' || s[i] > '9') return false;
            }
            int y = (s[0] - '0') * 1000 + (s[1] - '0') * 100 + (s[2] - '0') * 10 + (s[3] - '0');
            int mo = (s[5] - '0') * 10 + (s[6] - '0');
            int d = (s[8] - '0') * 10 + (s[9] - '0');
            if (y < 1 || mo < 1 || mo > 12) return false;
            bool leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
            int[] dim = { 31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
            if (d < 1 || d > dim[mo - 1]) return false;
            days = DaysFromCivil(y, mo, d);
            return true;
        }

        private static string Cell(IReadOnlyList<string> row, int c)
        {
            return c <= row.Count ? (row[c - 1] ?? "") : "";
        }

        private static string Nz(string s, int norm)
        {
            return norm != 0 ? Nayose.Nayose.NormalizeText(s, norm) : s;
        }

        /// <summary>キー（列ごとに「長さ:文字列」をつなげたもの）。キーの列のどれかが空なら null。</summary>
        private static string KeyOf(IReadOnlyList<string> row, Spec sp, int side)
        {
            var sb = new StringBuilder();
            foreach (int[] k in sp.Keys)
            {
                string c = Nz(Cell(row, k[side]), sp.Norm);
                if (c.Length == 0) return null;
                sb.Append(c.Length).Append(':').Append(c);
            }
            return sb.ToString();
        }

        /// <summary>組 1 つの評価結果。</summary>
        private sealed class Eval
        {
            public string Status;
            public List<int> Cols;
            public int Cost;
            public int Left;
            public int Right;
        }

        private static Eval Evaluate(IReadOnlyList<string> lrow, IReadOnlyList<string> rrow, Spec sp, int li, int ri)
        {
            var bad = new List<int>();
            var diff = new List<int>();
            int n = 0;
            foreach (Cmp c in sp.Cmps)
            {
                n++;
                string a = Cell(lrow, c.Left);
                string b = Cell(rrow, c.Right);
                if (c.Kind == Kind.Text)
                {
                    if (Nz(a, sp.Norm) != Nz(b, sp.Norm)) diff.Add(n);
                    continue;
                }
                long x, y;
                bool ok;
                if (c.Kind == Kind.Date)
                {
                    ok = ReadDate(a, out x);
                    if (ok) ok = ReadDate(b, out y); else y = 0;
                }
                else
                {
                    ok = ReadInt(a, out x);
                    if (ok) ok = ReadInt(b, out y); else y = 0;
                }
                if (!ok) bad.Add(n);
                else if (Math.Abs(x - y) > c.Tol) diff.Add(n);
            }
            if (bad.Count > 0) return new Eval { Status = "BAD", Cols = bad, Cost = bad.Count + diff.Count, Left = li, Right = ri };
            if (diff.Count > 0) return new Eval { Status = "DIFF", Cols = diff, Cost = diff.Count, Left = li, Right = ri };
            return new Eval { Status = "MATCH", Cols = new List<int>(), Cost = 0, Left = li, Right = ri };
        }

        private static string Join(List<int> cols)
        {
            var sb = new StringBuilder();
            for (int i = 0; i < cols.Count; i++)
            {
                if (i > 0) sb.Append(',');
                sb.Append(cols[i]);
            }
            return sb.ToString();
        }

        private static int Compare(Eval a, Eval b)
        {
            if (a.Cost != b.Cost) return a.Cost < b.Cost ? -1 : 1;
            if (a.Left != b.Left) return a.Left < b.Left ? -1 : 1;
            return a.Right < b.Right ? -1 : (a.Right > b.Right ? 1 : 0);
        }

        private static void Group(IReadOnlyList<string> keys, Dictionary<string, List<int>> by)
        {
            for (int i = 0; i < keys.Count; i++)
            {
                if (keys[i] == null) continue;
                List<int> list;
                if (!by.TryGetValue(keys[i], out list))
                {
                    list = new List<int>();
                    by[keys[i]] = list;
                }
                list.Add(i + 1);
            }
        }

        /// <summary>
        /// left・right（文字列の表。1 件 ＝ 列の並び）を spec に従って突き合わせる。
        /// 結果は、左の件番号順に 1 件ずつ、そのあとに右にだけあるもの（右の件番号順）。
        /// </summary>
        /// <exception cref="HikariKitTsugoException">spec が不正、列の番号が表の幅を超えるとき</exception>
        public static IReadOnlyList<MatchRow> Reconcile(IReadOnlyList<IReadOnlyList<string>> left, IReadOnlyList<IReadOnlyList<string>> right, string spec)
        {
            try
            {
                if (left == null) throw new ArgumentNullException(nameof(left));
                if (right == null) throw new ArgumentNullException(nameof(right));
                if (spec == null) throw new ArgumentNullException(nameof(spec));
                Spec sp = ParseSpec(spec);
                var tables = new[] { left, right };
                for (int side = 0; side < 2; side++)
                {
                    var tbl = tables[side];
                    if (tbl.Count == 0) continue;
                    int width = 0;
                    foreach (var r in tbl) width = Math.Max(width, r.Count);
                    foreach (int[] k in sp.Keys)
                        if (k[side] > width) throw Bad("列の番号が表の幅を超えています", TsugoErrorCodes.ColumnBeyondWidth);
                    foreach (Cmp c in sp.Cmps)
                        if ((side == 0 ? c.Left : c.Right) > width) throw Bad("列の番号が表の幅を超えています", TsugoErrorCodes.ColumnBeyondWidth);
                }
                var lkeys = new List<string>();
                var rkeys = new List<string>();
                foreach (var row in left) lkeys.Add(KeyOf(row, sp, 0));
                foreach (var row in right) rkeys.Add(KeyOf(row, sp, 1));
                var lby = new Dictionary<string, List<int>>();
                var rby = new Dictionary<string, List<int>>();
                Group(lkeys, lby);
                Group(rkeys, rby);
                var pairs = new Dictionary<int, Eval>();
                var usedRight = new HashSet<int>();
                foreach (var e in lby)
                {
                    List<int> ls = e.Value;
                    List<int> rs;
                    if (!rby.TryGetValue(e.Key, out rs)) continue;
                    var chosen = new List<Eval>();
                    if (!sp.Best)
                    {
                        for (int t = 0; t < Math.Min(ls.Count, rs.Count); t++)
                            chosen.Add(Evaluate(left[ls[t] - 1], right[rs[t] - 1], sp, ls[t], rs[t]));
                    }
                    else
                    {
                        var all = new List<Eval>();
                        foreach (int l in ls)
                            foreach (int r in rs)
                                all.Add(Evaluate(left[l - 1], right[r - 1], sp, l, r));
                        all.Sort(Compare);
                        var ul = new HashSet<int>();
                        var ur = new HashSet<int>();
                        foreach (Eval ev in all)
                        {
                            if (!ul.Contains(ev.Left) && !ur.Contains(ev.Right))
                            {
                                ul.Add(ev.Left);
                                ur.Add(ev.Right);
                                chosen.Add(ev);
                            }
                        }
                    }
                    foreach (Eval ev in chosen)
                    {
                        pairs[ev.Left] = ev;
                        usedRight.Add(ev.Right);
                    }
                }
                var result = new List<MatchRow>();
                for (int i = 1; i <= left.Count; i++)
                {
                    Eval ev;
                    if (lkeys[i - 1] == null) result.Add(new MatchRow("BAD", i, 0, ""));
                    else if (pairs.TryGetValue(i, out ev)) result.Add(new MatchRow(ev.Status, i, ev.Right, Join(ev.Cols)));
                    else result.Add(new MatchRow("LEFT", i, 0, ""));
                }
                for (int j = 1; j <= right.Count; j++)
                {
                    if (rkeys[j - 1] == null) result.Add(new MatchRow("BAD", 0, j, ""));
                    else if (!usedRight.Contains(j)) result.Add(new MatchRow("RIGHT", 0, j, ""));
                }
                return result;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TsugoErrorCodes.LookMatchReconcile, new object[] { left, right, spec }))
            {
                throw;
            }
        }

        /// <summary>結果を数えて <c>MATCH 件数|DIFF 件数|LEFT 件数|RIGHT 件数|BAD 件数</c> にする。</summary>
        /// <exception cref="HikariKitTsugoException">知らない状態があるとき</exception>
        public static string Summary(IReadOnlyList<MatchRow> result)
        {
            try
            {
                if (result == null) throw new ArgumentNullException(nameof(result));
                var counts = new int[Statuses.Length];
                foreach (MatchRow r in result)
                {
                    int i = Array.IndexOf(Statuses, r.Status);
                    if (i < 0) throw Bad("状態が不正です: " + r.Status, TsugoErrorCodes.BadStatus);
                    counts[i]++;
                }
                var sb = new StringBuilder();
                for (int i = 0; i < counts.Length; i++)
                {
                    if (i > 0) sb.Append('|');
                    sb.Append(Statuses[i]).Append(' ').Append(counts[i]);
                }
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TsugoErrorCodes.LookMatchSummary, new object[] { result }))
            {
                throw;
            }
        }
    }
}
