using System;
using System.Collections.Generic;
using System.Globalization;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Migrate;

namespace MileageTechno.HikariKit.Validate
{
    /// <summary>表の検査: 規則による誤りの一覧・重複・参照・行の中の列の間・合計と明細（関数 id <c>validate.table.*</c>）</summary>
    public static class TableCheck
    {
        private static string S(int n)
        {
            return n.ToString(CultureInfo.InvariantCulture);
        }

        private static List<int> KeyCols(IList<string> cols)
        {
            if (cols.Count == 0 || cols.Count > 20) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadKeyColumns);
            var output = new List<int>();
            foreach (string c in cols)
            {
                if (!MigrateCore.IsDig(c) || c.Length > 4 || c[0] == '0' || int.Parse(c, CultureInfo.InvariantCulture) > MigrateCore.MaxCols
                    || output.Contains(int.Parse(c, CultureInfo.InvariantCulture)))
                    throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadKeyColumns);
                output.Add(int.Parse(c, CultureInfo.InvariantCulture));
            }
            return output;
        }

        private static string JoinCols(List<int> cols)
        {
            var parts = new List<string>();
            foreach (int c in cols) parts.Add(S(c));
            return string.Join("+", parts.ToArray());
        }

        // ---- 行の間の検査
        private static readonly string[] RowKinds = { "le", "lt", "eq", "ne", "sumeq", "prodeq", "reqif", "reqany" };

        private sealed class RowRule
        {
            public string K;
            public List<int> Cols;
            public string Extra;
        }

        private static int RuleCol(string x, string w)
        {
            if (!MigrateCore.IsDig(x) || x.Length > 4 || x[0] == '0' || int.Parse(x, CultureInfo.InvariantCulture) > MigrateCore.MaxCols) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
            return int.Parse(x, CultureInfo.InvariantCulture);
        }

        private static List<RowRule> PrepRowRules(IList<string[]> rr)
        {
            if (rr.Count > 10000) throw Fail.Range("範囲の外です", ValidateErrorCodes.TooManyRules);
            var output = new List<RowRule>();
            for (int i = 1; i <= rr.Count; i++)
            {
                string[] r = rr[i - 1];
                string w = "rules:" + S(i);
                if (r.Length == 0 || Array.IndexOf(RowKinds, r[0]) < 0) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                string k = r[0];
                if (k == "le" || k == "lt" || k == "eq" || k == "ne")
                {
                    if ((r.Length != 3 && r.Length != 4) || (r.Length == 4 && r[3] != "n" && r[3] != "d" && r[3] != "s")) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                    output.Add(new RowRule { K = k, Cols = new List<int> { RuleCol(r[1], w), RuleCol(r[2], w) }, Extra = r.Length == 4 ? r[3] : "n" });
                }
                else if (k == "sumeq")
                {
                    if (r.Length < 3) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                    output.Add(new RowRule { K = k, Cols = AllCols(r, w) });
                }
                else if (k == "prodeq")
                {
                    if (r.Length != 4) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                    output.Add(new RowRule { K = k, Cols = AllCols(r, w) });
                }
                else if (k == "reqif")
                {
                    if (r.Length != 4) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                    output.Add(new RowRule { K = k, Cols = new List<int> { RuleCol(r[1], w), RuleCol(r[3], w) }, Extra = r[2] });
                }
                else
                {
                    if (r.Length < 3) throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                    output.Add(new RowRule { K = k, Cols = AllCols(r, w) });
                }
            }
            return output;
        }

        private static List<int> AllCols(string[] r, string w)
        {
            var l = new List<int>();
            for (int i = 1; i < r.Length; i++) l.Add(RuleCol(r[i], w));
            return l;
        }

        private sealed class CmpVal
        {
            public bool Ok;
            public DecNum N;
            public string Str;
        }

        /// <summary>比べるための値にする。n 数・d 日付・s 文字列。読めなければ Ok が false</summary>
        private static CmpVal ReadCmp(string v, string t)
        {
            var r = new CmpVal();
            if (t == "n")
            {
                try
                {
                    r.N = MigrateCore.ReadNumber(v, 0);
                    r.Ok = true;
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    r.Ok = false;
                }
            }
            else if (t == "d")
            {
                r.Str = RuleCheck.DateIso(v);
                r.Ok = r.Str != null;
            }
            else
            {
                r.Str = v;
                r.Ok = true;
            }
            return r;
        }

        private static int Cmp(CmpVal a, CmpVal b, string t)
        {
            if (t == "n") return MigrateCore.DecCmp(a.N, b.N);
            int c = MigrateCore.CompareCp(a.Str, b.Str);
            return c < 0 ? -1 : (c > 0 ? 1 : 0);
        }

        private static readonly string[] CheckOptNames = { "header", "trim", "nulls", "all", "max_errors" };

        /// <summary>表を検査の定義で検査して、誤りの一覧（行|列|番号|理由|値）を返す</summary>
        public static List<string[]> Check(IList<string[]> table, IList<string[]> rules, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, CheckOptNames);
                bool header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                bool nulls = MigrateCore.OptInt(o, "nulls", 0, 1, 0) != 0;
                bool allf = MigrateCore.OptInt(o, "all", 0, 1, 0) != 0;
                int maxe = (int)MigrateCore.OptInt(o, "max_errors", 1, 10000000, 1000000);
                SortedDictionary<int, List<RuleCheck.ColRule>> cols = RuleCheck.PrepRules(rules);
                MigrateCore.CheckTable(table);
                var output = new List<string[]>();
                for (int ri = 1; ri <= table.Count; ri++)
                {
                    if (header && ri == 1) continue;
                    string[] row = table[ri - 1];
                    foreach (KeyValuePair<int, List<RuleCheck.ColRule>> kv in cols)
                    {
                        int col = kv.Key;
                        string raw = MigrateCore.Cell(row, col);
                        string v = trim ? MigrateCore.Strip(raw) : raw;
                        bool blank = nulls ? MigrateCore.IsBlank(v) : MigrateCore.Strip(v).Length == 0;
                        foreach (RuleCheck.ColRule cr in kv.Value)
                        {
                            int code = RuleCheck.Find(cr.Kind).Code;
                            bool bad;
                            if (cr.Kind == "required") bad = blank;
                            else if (blank) continue;
                            else bad = !RuleCheck.RunRuleSafe(cr.Kind, v, cr.Params);
                            if (bad)
                            {
                                output.Add(new[] { S(ri), S(col), S(code), ReasonTable.Get(code), raw });
                                if (output.Count >= maxe) return output;
                                if (!allf) break;
                                if (cr.Kind == "required") break;
                            }
                        }
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheck, new object[] { table, rules, options }))
            {
                throw;
            }
        }

        /// <summary>誤りの一覧を理由ごとに数える（番号|理由|件数）。誤りの一覧は 行|列|番号|理由|値 の 5 列</summary>
        public static List<string[]> Summary(IList<string[]> errors)
        {
            try
            {
                var cnt = new SortedDictionary<BigInteger, int>();
                foreach (string[] r in errors) if (r.Length != 5) throw Fail.Shape();
                foreach (string[] r in errors)
                {
                    if (!MigrateCore.IsDig(r[2])) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadErrorList);
                    BigInteger k = BigInteger.Parse(r[2], CultureInfo.InvariantCulture);
                    int n;
                    cnt.TryGetValue(k, out n);
                    cnt[k] = n + 1;
                }
                var output = new List<string[]>();
                foreach (KeyValuePair<BigInteger, int> kv in cnt)
                {
                    string reason = "";
                    if (kv.Key <= int.MaxValue) reason = ReasonTable.Find((int)kv.Key) ?? "";
                    output.Add(new[] { kv.Key.ToString(CultureInfo.InvariantCulture), reason, S(kv.Value) });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableSummary, new object[] { errors }))
            {
                throw;
            }
        }

        /// <summary>キーの重複を見つける（行|先の行|キーの列…）</summary>
        public static List<string[]> FindDuplicates(IList<string[]> table, IList<string> keys, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "fold", "skip_blank" });
                bool header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                int fold = (int)MigrateCore.OptInt(o, "fold", 0, 7, 0);
                bool skip = MigrateCore.OptInt(o, "skip_blank", 0, 1, 0) != 0;
                List<int> kc = KeyCols(keys);
                var seen = new Dictionary<string, int>(StringComparer.Ordinal);
                var output = new List<string[]>();
                foreach (NumberedRow nr in MigrateCore.DataRows(table, header))
                {
                    var cs = new List<string>();
                    foreach (int c in kc) cs.Add(MigrateCore.Cell(nr.Row, c));
                    if (skip && AllBlank(cs)) continue;
                    string k = FoldedKey(cs, fold);
                    int first;
                    if (seen.TryGetValue(k, out first))
                    {
                        var row = new List<string> { S(nr.Index), S(first) };
                        row.AddRange(cs);
                        output.Add(row.ToArray());
                    }
                    else seen[k] = nr.Index;
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableFindDuplicates, new object[] { table, keys, options }))
            {
                throw;
            }
        }

        private static bool AllBlank(IList<string> cs)
        {
            foreach (string x in cs) if (MigrateCore.Strip(x).Length != 0) return false;
            return true;
        }

        private static string FoldedKey(IList<string> cs, int fold)
        {
            var parts = new List<string>();
            foreach (string x in cs) parts.Add(MigrateCore.FoldKey(x, fold));
            return MigrateCore.JoinKey(parts);
        }

        /// <summary>コードが別の表にあるか調べる（参照の検査）。行|列|191|理由|値</summary>
        public static List<string[]> CheckRef(IList<string[]> table, IList<string> cols, IList<string[]> reference, IList<string> refcols, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "ref_header", "fold", "skip_blank" });
                bool header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool rheader = MigrateCore.OptInt(o, "ref_header", 0, 1, 0) != 0;
                int fold = (int)MigrateCore.OptInt(o, "fold", 0, 7, 0);
                bool skip = MigrateCore.OptInt(o, "skip_blank", 0, 1, 1) != 0;
                List<int> kc = KeyCols(cols);
                List<int> rc = KeyCols(refcols);
                if (kc.Count != rc.Count) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.KeyColumnCountMismatch);
                var keys = new HashSet<string>(StringComparer.Ordinal);
                foreach (NumberedRow nr in MigrateCore.DataRows(reference, rheader))
                {
                    var cs = new List<string>();
                    foreach (int c in rc) cs.Add(MigrateCore.Cell(nr.Row, c));
                    keys.Add(FoldedKey(cs, fold));
                }
                var output = new List<string[]>();
                foreach (NumberedRow nr in MigrateCore.DataRows(table, header))
                {
                    var cs = new List<string>();
                    foreach (int c in kc) cs.Add(MigrateCore.Cell(nr.Row, c));
                    if (skip && AllBlank(cs)) continue;
                    if (!keys.Contains(FoldedKey(cs, fold)))
                        output.Add(new[] { S(nr.Index), JoinCols(kc), "191", ReasonTable.Get(191), string.Join(",", cs.ToArray()) });
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckRef, new object[] { table, cols, reference, refcols, options }))
            {
                throw;
            }
        }

        /// <summary>行の中の列の間を検査する（開始日≦終了日・合計＝和・数量×単価＝金額 など）。行|列|番号|理由|値</summary>
        public static List<string[]> CheckRows(IList<string[]> table, IList<string[]> rr, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "header", "trim" });
                bool header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                List<RowRule> rules = PrepRowRules(rr);
                var output = new List<string[]>();
                foreach (NumberedRow nr in MigrateCore.DataRows(table, header))
                {
                    foreach (RowRule rule in rules)
                    {
                        string k = rule.K;
                        var vals = new List<string>();
                        foreach (int c in rule.Cols)
                        {
                            string v = MigrateCore.Cell(nr.Row, c);
                            vals.Add(trim ? MigrateCore.Strip(v) : v);
                        }
                        int ri = nr.Index;
                        Action<int> err = code =>
                            output.Add(new[] { S(ri), JoinCols(rule.Cols), S(code), ReasonTable.Get(code), string.Join(",", vals.ToArray()) });
                        if (k == "le" || k == "lt" || k == "eq" || k == "ne")
                        {
                            string a = vals[0], b = vals[1];
                            if (MigrateCore.Strip(a).Length == 0 || MigrateCore.Strip(b).Length == 0) continue;
                            CmpVal x = ReadCmp(a, rule.Extra), y = ReadCmp(b, rule.Extra);
                            if (!x.Ok || !y.Ok)
                            {
                                err(185);
                                continue;
                            }
                            int c = Cmp(x, y, rule.Extra);
                            bool bad;
                            int code;
                            if (k == "le")
                            {
                                bad = c > 0;
                                code = 181;
                            }
                            else if (k == "lt")
                            {
                                bad = c >= 0;
                                code = 182;
                            }
                            else if (k == "eq")
                            {
                                bad = c != 0;
                                code = 183;
                            }
                            else
                            {
                                bad = c == 0;
                                code = 184;
                            }
                            if (bad) err(code);
                        }
                        else if (k == "sumeq")
                        {
                            if (MigrateCore.Strip(vals[0]).Length == 0) continue;
                            DecNum tot;
                            var parts = new List<DecNum>();
                            try
                            {
                                tot = MigrateCore.ReadNumber(vals[0], 0);
                                for (int x = 1; x < vals.Count; x++) if (MigrateCore.Strip(vals[x]).Length != 0) parts.Add(MigrateCore.ReadNumber(vals[x], 0));
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                err(185);
                                continue;
                            }
                            parts.Add(new DecNum(BigInteger.Zero, 0));
                            DecNum s = MigrateCore.SumScaled(parts, false);
                            if (MigrateCore.DecCmp(tot, s) != 0) err(186);
                        }
                        else if (k == "prodeq")
                        {
                            bool anyBlank = false;
                            foreach (string v in vals) if (MigrateCore.Strip(v).Length == 0) anyBlank = true;
                            if (anyBlank) continue;
                            DecNum tot, a, b;
                            try
                            {
                                tot = MigrateCore.ReadNumber(vals[0], 0);
                                a = MigrateCore.ReadNumber(vals[1], 0);
                                b = MigrateCore.ReadNumber(vals[2], 0);
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                err(185);
                                continue;
                            }
                            if (MigrateCore.DecCmp(tot, new DecNum(a.V * b.V, a.S + b.S)) != 0) err(187);
                        }
                        else if (k == "reqif")
                        {
                            if (vals[0] == rule.Extra && MigrateCore.Strip(vals[1]).Length == 0) err(188);
                        }
                        else
                        {
                            if (AllBlank(vals)) err(189);
                        }
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckRows, new object[] { table, rr, options }))
            {
                throw;
            }
        }

        private static readonly string[] SumNames = { "key", "value", "tkey", "tvalue" };

        /// <summary>合計が明細の和と合うか調べる。行|列|番号|理由|値（番号 201 合計が合わない・202 明細に対応する合計が無い・203 金額として読めない）</summary>
        public static List<string[]> CheckSum(IList<string[]> detail, IList<string[]> totals, string spec)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(spec, new[] { "key", "value", "tkey", "tvalue", "header", "total_header", "trim" }, SumNames);
                var cs = new List<int>();
                foreach (string name in SumNames)
                {
                    string v = o.Get(name);
                    if (!MigrateCore.IsDig(v) || v.Length > 4 || v[0] == '0' || int.Parse(v, CultureInfo.InvariantCulture) > MigrateCore.MaxCols) throw Fail.Invalid(name, "不正な値です", ValidateErrorCodes.BadSumColumn);
                    cs.Add(int.Parse(v, CultureInfo.InvariantCulture));
                }
                int kcol = cs[0], vcol = cs[1], tkcol = cs[2], tvcol = cs[3];
                bool h = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                bool th = MigrateCore.OptInt(o, "total_header", 0, 1, 0) != 0;
                bool trim = MigrateCore.OptInt(o, "trim", 0, 1, 0) != 0;
                Func<string[], int, string> key = (r, c) =>
                {
                    string v = MigrateCore.Cell(r, c);
                    return trim ? MigrateCore.Strip(v) : v;
                };
                var sums = new Dictionary<string, List<DecNum>>(StringComparer.Ordinal);
                var badRows = new List<int>();
                foreach (NumberedRow nr in MigrateCore.DataRows(detail, h))
                {
                    string k = key(nr.Row, kcol);
                    string v = MigrateCore.Cell(nr.Row, vcol);
                    List<DecNum> l;
                    if (!sums.TryGetValue(k, out l)) sums[k] = l = new List<DecNum>();
                    if (MigrateCore.Strip(v).Length == 0) continue;
                    try
                    {
                        l.Add(MigrateCore.ReadNumber(v, 0));
                    }
                    catch (Exception e) when (MigrateCore.IsCaught(e))
                    {
                        badRows.Add(nr.Index);
                    }
                }
                var out203 = new List<string[]>();
                foreach (int ri in badRows) out203.Add(new[] { S(ri), S(vcol), "203", ReasonTable.Get(203), MigrateCore.Cell(detail[ri - 1], vcol) });
                var tkeys = new HashSet<string>(StringComparer.Ordinal);
                var e201 = new List<string[]>();
                var t203 = new List<string[]>();
                foreach (NumberedRow nr in MigrateCore.DataRows(totals, th))
                {
                    string k = key(nr.Row, tkcol);
                    tkeys.Add(k);
                    string tv = MigrateCore.Cell(nr.Row, tvcol);
                    if (MigrateCore.Strip(tv).Length == 0) continue;
                    DecNum t;
                    try
                    {
                        t = MigrateCore.ReadNumber(tv, 0);
                    }
                    catch (Exception e) when (MigrateCore.IsCaught(e))
                    {
                        t203.Add(new[] { S(nr.Index), S(tvcol), "203", ReasonTable.Get(203), tv });
                        continue;
                    }
                    List<DecNum> l;
                    var parts = sums.TryGetValue(k, out l) ? new List<DecNum>(l) : new List<DecNum>();
                    parts.Add(new DecNum(BigInteger.Zero, 0));
                    DecNum s = MigrateCore.SumScaled(parts, false);
                    if (MigrateCore.DecCmp(t, s) != 0)
                        e201.Add(new[] { S(nr.Index), S(tvcol), "201", ReasonTable.Get(201), tv + "/" + MigrateCore.FmtDec(s.V, s.S) });
                }
                var e202 = new List<string[]>();
                foreach (NumberedRow nr in MigrateCore.DataRows(detail, h))
                    if (!tkeys.Contains(key(nr.Row, kcol))) e202.Add(new[] { S(nr.Index), S(kcol), "202", ReasonTable.Get(202), MigrateCore.Cell(nr.Row, kcol) });
                var output = new List<string[]>();
                output.AddRange(e201);
                output.AddRange(e202);
                output.AddRange(out203);
                output.AddRange(t203);
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookTableCheckSum, new object[] { detail, totals, spec }))
            {
                throw;
            }
        }
    }
}
