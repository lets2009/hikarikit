using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Dates;
using MileageTechno.HikariKit.DatesText;
using MileageTechno.HikariKit.Text;
using NayoseLib = MileageTechno.HikariKit.Nayose.Nayose;
using NumberCheckDigits = MileageTechno.HikariKit.Number.CheckDigits;
using NumberPhone = MileageTechno.HikariKit.Number.PhoneNumbers;

namespace MileageTechno.HikariKit.Migrate
{
    /// <summary>変換の種類の引数 1 つの仕様（整数・文字列・候補から選ぶ）</summary>
    internal sealed class PSpec
    {
        public int Type;                // 0 整数・1 文字列・2 候補
        public long Lo, Hi;             // 整数の範囲
        public bool HasDefault;
        public long IntDefault;
        public string StrDefault;
        public bool AllowEmpty;         // 文字列で空を許すか
        public string[] Cands;

        public static PSpec I(long lo, long hi)
        {
            return new PSpec { Type = 0, Lo = lo, Hi = hi };
        }

        public static PSpec I(long lo, long hi, long d)
        {
            return new PSpec { Type = 0, Lo = lo, Hi = hi, HasDefault = true, IntDefault = d };
        }

        public static PSpec S()
        {
            return new PSpec { Type = 1, AllowEmpty = true };
        }

        public static PSpec S(string d)
        {
            return new PSpec { Type = 1, AllowEmpty = true, HasDefault = true, StrDefault = d };
        }

        public static PSpec SN()
        {
            return new PSpec { Type = 1, AllowEmpty = false };
        }

        public static PSpec E(string[] cands, string d)
        {
            return new PSpec { Type = 2, Cands = cands, HasDefault = true, StrDefault = d };
        }
    }

    /// <summary>変換の種類 1 つ（引数の仕様・読み取りの種類か・関数）</summary>
    internal sealed class KindDef
    {
        public PSpec[] Spec;
        public bool Reads;      // 空の値は変換せず空のまま
        public Func<string, object[], string> Fn;       // null は concat（apply だけ）
    }

    /// <summary>変換の種類（kind）を名前で選ぶ値・列・表の一括変換と、桁あふれの検出（関数 id <c>migrate.convert.*</c>）</summary>
    public static class MigrateConvert
    {
        private static string Strip(string s)
        {
            return MigrateCore.Strip(s);
        }

        private static DateTime ParseDateStripped(string t)
        {
            return DateText.ParseDate(Strip(t));
        }

        private static string Iso(DateTime d)
        {
            return d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        }

        private static readonly Dictionary<string, KindDef> KindTable = BuildKinds();

        private static void Add(Dictionary<string, KindDef> d, string name, PSpec[] spec, bool reads, Func<string, object[], string> fn)
        {
            d[name] = new KindDef { Spec = spec, Reads = reads, Fn = fn };
        }

        private static Dictionary<string, KindDef> BuildKinds()
        {
            var d = new Dictionary<string, KindDef>(StringComparer.Ordinal);
            int maxLen = MigrateCore.MaxLen;
            Add(d, "copy", new PSpec[0], false, (t, p) => t);
            Add(d, "trim", new PSpec[0], false, (t, p) => Strip(t));
            Add(d, "const", new[] { PSpec.S() }, false, (t, p) => (string)p[0]);
            Add(d, "default", new[] { PSpec.S() }, false, (t, p) => MigrateCore.IsBlank(t) ? (string)p[0] : t);
            Add(d, "blank", new PSpec[0], false, (t, p) => MigrateCore.IsBlank(t) ? "" : t);
            Add(d, "upper", new PSpec[0], false, (t, p) =>
            {
                var cs = t.ToCharArray();
                for (int i = 0; i < cs.Length; i++) if (cs[i] >= 'a' && cs[i] <= 'z') cs[i] = (char)(cs[i] - 32);
                return new string(cs);
            });
            Add(d, "lower", new PSpec[0], false, (t, p) => MigrateCore.AsciiLower(t));
            Add(d, "substr", new[] { PSpec.I(1, maxLen), PSpec.I(0, maxLen) }, false,
                (t, p) => MigrateValue.Substr(t, (int)p[0], (int)p[1]));
            Add(d, "split", new[] { PSpec.SN(), PSpec.I(1, maxLen) }, false,
                (t, p) => MigrateValue.SplitPart(t, (string)p[0], (int)p[1]));
            Add(d, "pad", new[] { PSpec.I(0, maxLen), PSpec.S("0"), PSpec.E(new[] { "L", "R" }, "L") }, false,
                (t, p) => MigrateValue.Pad(t, (int)p[0], (string)p[1], (string)p[2] == "L" ? 0 : 1));
            Add(d, "replace", new[] { PSpec.SN(), PSpec.S() }, false, (t, p) => t.Replace((string)p[0], (string)p[1]));
            Add(d, "digits", new PSpec[0], false, (t, p) =>
            {
                var sb = new System.Text.StringBuilder();
                foreach (char c in MigrateCore.FoldWidth(t)) if (c >= '0' && c <= '9') sb.Append(c);
                return sb.ToString();
            });
            Add(d, "fit", new[] { PSpec.I(1, maxLen), PSpec.E(new[] { "chars", "cp932", "utf8" }, "chars"), PSpec.E(new[] { "cut", "error" }, "cut") }, false,
                (t, p) => MigrateValue.FitText(t, (int)p[0], Array.IndexOf(new[] { "chars", "cp932", "utf8" }, (string)p[1]),
                    Array.IndexOf(new[] { "cut", "error" }, (string)p[2])));
            Add(d, "bool", new[] { PSpec.S("true"), PSpec.S("false") }, true, (t, p) =>
            {
                bool? b = MigrateCore.ParseBool(t);
                return b.HasValue && b.Value ? (string)p[0] : (string)p[1];
            });
            Add(d, "number", new[] { PSpec.I(0, 2, 0) }, true, (t, p) => MigrateValue.ParseNumber(t, (int)p[0]));
            Add(d, "scale", new[] { PSpec.I(0, 18), PSpec.I(0, 3, 1) }, true, (t, p) => MigrateValue.SetScale(t, (int)p[0], (int)p[1]));
            Add(d, "decimal", new[] { PSpec.I(1, 38), PSpec.I(0, 38), PSpec.I(0, 3, 1) }, true,
                (t, p) => MigrateValue.FitDecimal(t, (int)p[0], (int)p[1], (int)p[2]));
            Add(d, "int", new[] { PSpec.E(new[] { "8", "16", "32", "64" }, "64"), PSpec.E(new[] { "0", "1" }, "1") }, true,
                (t, p) => MigrateValue.FitInt(t, int.Parse((string)p[0], CultureInfo.InvariantCulture), (string)p[1] == "1"));
            Add(d, "date", new PSpec[0], true, (t, p) => Iso(ParseDateStripped(t)));
            Add(d, "wareki", new PSpec[0], true, (t, p) => Iso(MigrateCore.Lib(() => Wareki.Parse(Strip(t)))));
            Add(d, "date_format", new[] { PSpec.SN() }, true, (t, p) => DateText.FormatDate(ParseDateStripped(t), (string)p[0]));
            Add(d, "year_month", new PSpec[0], true, (t, p) => DateText.ParseYearMonth(Strip(t)));
            Add(d, "wareki_format", new[] { PSpec.I(0, 3, 0) }, true, (t, p) =>
            {
                DateTime dt = ParseDateStripped(t);
                return MigrateCore.Lib(() => Wareki.Format(dt, (WarekiStyle)(int)p[0]));
            });
            Add(d, "hankaku", new[] { PSpec.I(0, 15, 15) }, false, (t, p) => MigrateCore.Lib(() => Kana.ToHankaku(t, (KanaFlags)(int)p[0])));
            Add(d, "zenkaku", new[] { PSpec.I(0, 15, 15) }, false, (t, p) => MigrateCore.Lib(() => Kana.ToZenkaku(t, (KanaFlags)(int)p[0])));
            Add(d, "hira2kata", new PSpec[0], false, (t, p) => MigrateCore.Lib(() => Kana.HiraganaToKatakana(t)));
            Add(d, "kata2hira", new PSpec[0], false, (t, p) => MigrateCore.Lib(() => Kana.KatakanaToHiragana(t)));
            Add(d, "nayose_text", new[] { PSpec.I(0, 255, 63) }, false, (t, p) => MigrateCore.Lib(() => NayoseLib.NormalizeText(t, (int)p[0])));
            Add(d, "nayose_company", new[] { PSpec.I(0, 255, 63), PSpec.I(0, 2, 0) }, false,
                (t, p) => MigrateCore.Lib(() => NayoseLib.NormalizeCompany(t, (int)p[0], (int)p[1])));
            Add(d, "nayose_person", new[] { PSpec.I(0, 255, 63) }, false, (t, p) => MigrateCore.Lib(() => NayoseLib.NormalizePerson(t, (int)p[0])));
            Add(d, "nayose_kana", new[] { PSpec.I(0, 255, 63) }, false, (t, p) => MigrateCore.Lib(() => NayoseLib.NormalizeKana(t, (int)p[0])));
            Add(d, "nayose_address", new[] { PSpec.I(0, 255, 63) }, false, (t, p) => MigrateCore.Lib(() => NayoseLib.NormalizeAddress(t, (int)p[0])));
            Add(d, "kanji", new PSpec[0], false, (t, p) => MigrateCore.Lib(() => NayoseLib.StandardKanji(t)));
            Add(d, "phone", new PSpec[0], true, (t, p) => MigrateCore.Lib(() => NumberPhone.FormatPhone(Strip(t))));
            Add(d, "postal", new PSpec[0], true, (t, p) => MigrateCore.Lib(() => NumberPhone.FormatPostalCode(Strip(t))));
            Add(d, "cp932_safe", new PSpec[0], false, (t, p) => MigrateCore.Lib(() => Cp932.ToCp932Safe(t)));
            Add(d, "code_normalize", new PSpec[0], false, (t, p) => MigrateCore.Lib(() => NumberCheckDigits.Normalize(t)));
            Add(d, "concat", new[] { PSpec.S("") }, false, null);       // 複数の元の列をつなぐ（apply だけ）
            return d;
        }

        /// <summary>種類の定義（無ければ null）。validate など同じ assembly の中で使う</summary>
        internal static KindDef FindKind(string kind)
        {
            KindDef k;
            return KindTable.TryGetValue(kind, out k) ? k : null;
        }

        /// <summary>引数の並びを検査して、既定値を補った型つきの並び（整数は int・ほかは string）にする。誤りは !INVALID</summary>
        internal static object[] NormParams(string kind, IList<string> parameters)
        {
            KindDef kd = FindKind(kind);
            if (kd == null) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
            PSpec[] spec = kd.Spec;
            if (parameters.Count > spec.Length) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
            var output = new object[spec.Length];
            for (int i = 0; i < spec.Length; i++)
            {
                PSpec sp = spec[i];
                if (i < parameters.Count)
                {
                    string p = parameters[i];
                    if (sp.Type == 0)
                    {
                        if (!MigrateCore.IsDig(p) || p.Length > 9) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
                        long v = long.Parse(p, CultureInfo.InvariantCulture);
                        if (v < sp.Lo || v > sp.Hi) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
                        output[i] = (int)v;
                    }
                    else if (sp.Type == 2)
                    {
                        if (Array.IndexOf(sp.Cands, p) < 0) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
                        output[i] = p;
                    }
                    else
                    {
                        if (p.Length == 0 && !sp.AllowEmpty) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
                        output[i] = p;
                    }
                }
                else
                {
                    if (!sp.HasDefault) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
                    if (sp.Type == 0) output[i] = (int)sp.IntDefault;
                    else output[i] = sp.StrDefault;
                }
            }
            if (kind == "decimal" && (int)output[1] > (int)output[0]) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadParam);
            return output;
        }

        /// <summary>値を 1 つ、名前で選んだ変換にかける（kind を検査してから）</summary>
        internal static string ConvertValue(string text, string kind, IList<string> parameters)
        {
            object[] p = NormParams(kind, parameters);
            KindDef kd = FindKind(kind);
            if (kd.Fn == null) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.ConcatNeedsTable);
            if (kd.Reads && MigrateCore.IsBlank(text)) return "";
            MigrateCore.SurrogateFree(text);
            return kd.Fn(text, p);
        }

        /// <summary>変換の規則 1 つ（定義の表の 1 行）</summary>
        internal sealed class Rule
        {
            public string Name;
            public List<int> Srcs;
            public string Kind;
            public object[] Params;
        }

        // ---- 定義の表 `新しい列の名前|元の列|種類|引数…`
        internal static List<Rule> PrepDefs(IList<string[]> defs, int ncols)
        {
            if (defs.Count > MigrateCore.MaxCols) throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRules);
            if (defs.Count == 0) throw Fail.Invalid("defs:0", "不正な値です", MigrateErrorCodes.EmptyDefs);
            var rules = new List<Rule>();
            for (int i = 1; i <= defs.Count; i++)
            {
                string[] r = defs[i - 1];
                string w = "defs:" + i.ToString(CultureInfo.InvariantCulture);
                if (r.Length < 3) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow);
                string name = r[0], src = r[1], kind = r[2];
                if (FindKind(kind) == null) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow);
                var srcs = new List<int>();
                if (src == "0")
                {
                    if (kind != "const") throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow);
                }
                else
                {
                    string[] parts = src.Split('+');
                    if (parts.Length > 1 && kind != "concat") throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow);
                    foreach (string p in parts)
                    {
                        if (!MigrateCore.IsDig(p) || p.Length > 4 || p[0] == '0' || int.Parse(p, CultureInfo.InvariantCulture) > MigrateCore.MaxCols)
                            throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource);
                        int n = int.Parse(p, CultureInfo.InvariantCulture);
                        if (ncols != 0 && n > ncols) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource);
                        srcs.Add(n);
                    }
                    if (parts.Length > MigrateCore.MaxLen) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefSource);
                }
                if (kind == "const" && src != "0" && srcs.Count != 1) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadDefRow);
                object[] prm;
                try
                {
                    var rest = new List<string>();
                    for (int k = 3; k < r.Length; k++) rest.Add(r[k]);
                    prm = NormParams(kind, rest);
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    throw Fail.Invalid(w, errorCode: MigrateCore.ErrorCodeOf(e));
                }
                rules.Add(new Rule { Name = name, Srcs = srcs, Kind = kind, Params = prm });
            }
            return rules;
        }

        private static string ApplyRule(string[] row, Rule rule)
        {
            if (rule.Kind == "concat")
            {
                foreach (int c in rule.Srcs) MigrateCore.SurrogateFree(MigrateCore.Cell(row, c));
                var parts = new List<string>();
                foreach (int c in rule.Srcs) parts.Add(MigrateCore.Cell(row, c));
                return string.Join((string)rule.Params[0], parts.ToArray());
            }
            string text = rule.Srcs.Count > 0 ? MigrateCore.Cell(row, rule.Srcs[0]) : "";
            KindDef spec = FindKind(rule.Kind);
            if (spec.Reads && MigrateCore.IsBlank(text)) return "";
            MigrateCore.SurrogateFree(text);
            return spec.Fn(text, rule.Params);
        }

        private static List<string[]> ConvertTable(IList<string[]> table, List<Rule> rules, bool header, int onError, List<string[]> errs)
        {
            MigrateCore.CheckTable(table);
            var output = new List<string[]>();
            if (header && table.Count > 0)
            {
                var h = new string[rules.Count];
                for (int i = 0; i < h.Length; i++) h[i] = rules[i].Name;
                output.Add(h);
            }
            for (int ri = 1; ri <= table.Count; ri++)
            {
                if (header && ri == 1) continue;
                string[] row = table[ri - 1];
                var nw = new List<string>();
                for (int k = 1; k <= rules.Count; k++)
                {
                    Rule rule = rules[k - 1];
                    try
                    {
                        nw.Add(ApplyRule(row, rule));
                    }
                    catch (Exception e) when (MigrateCore.IsCaught(e))
                    {
                        if (errs != null)
                        {
                            string src = rule.Srcs.Count > 0 ? MigrateCore.Cell(row, rule.Srcs[0]) : "";
                            errs.Add(new[] { Num.Str(ri), Num.Str(k), rule.Name, MigrateCore.CodeOf(e), src });
                        }
                        if (errs == null && onError == 0) throw MigrateCore.At(e, Num.Str(ri) + ":" + Num.Str(k));
                        if (onError == 2 && rule.Srcs.Count > 0) nw.Add(MigrateCore.Cell(row, rule.Srcs[0]));
                        else nw.Add("");
                    }
                }
                output.Add(nw.ToArray());
            }
            return output;
        }

        private static void ConvOpts(string options, out bool header, out int onError)
        {
            Spec o = MigrateCore.ParseOpts(options, new[] { "header", "on_error" });
            header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
            onError = (int)MigrateCore.OptInt(o, "on_error", 0, 2, 0);
        }

        /// <summary>値を 1 つ、名前で選んだ変換にかける</summary>
        public static string Value(string text, string kind, IList<string> parameters)
        {
            try
            {
                return ConvertValue(text, kind, parameters);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertValue, new object[] { text, kind, parameters }))
            {
                throw;
            }
        }

        /// <summary>変換の種類の一覧</summary>
        public static List<string> Kinds()
        {
            return MigrateCore.SortedCp(KindTable.Keys);
        }

        /// <summary>表を、定義（新しい列 ← 元の列・種類・引数）で一括変換する</summary>
        public static List<string[]> Apply(IList<string[]> table, IList<string[]> defs, string options)
        {
            try
            {
                bool header;
                int onError;
                ConvOpts(options, out header, out onError);
                List<Rule> rules = PrepDefs(defs, MigrateCore.Width(table));
                return ConvertTable(table, rules, header, onError, null);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertApply, new object[] { table, defs, options }))
            {
                throw;
            }
        }

        /// <summary>変換の定義の誤りを調べる（規則の数を返す）</summary>
        public static int CheckDefs(IList<string[]> defs, int ncols)
        {
            try
            {
                if (ncols < 0) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.BadArgument);
                return PrepDefs(defs, ncols).Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertCheckDefs, new object[] { defs, ncols }))
            {
                throw;
            }
        }

        /// <summary>変換で誤りになったセルの一覧（移行の報告書の材料）</summary>
        public static List<string[]> Errors(IList<string[]> table, IList<string[]> defs, string options)
        {
            try
            {
                bool header;
                int onError;
                ConvOpts(options, out header, out onError);
                List<Rule> rules = PrepDefs(defs, MigrateCore.Width(table));
                var errs = new List<string[]>();
                ConvertTable(table, rules, header, 1, errs);
                return errs;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertErrors, new object[] { table, defs, options }))
            {
                throw;
            }
        }

        /// <summary>表の 1 列だけを変換する</summary>
        public static List<string[]> ApplyColumn(IList<string[]> table, int col, string kind, IList<string> parameters, string options)
        {
            try
            {
                bool header;
                int onError;
                ConvOpts(options, out header, out onError);
                MigrateCore.NeedCol(col);
                NormParams(kind, parameters);
                if (FindKind(kind).Fn == null) throw Fail.Invalid(null, "不正な値です", MigrateErrorCodes.ConcatNeedsTable);
                MigrateCore.CheckTable(table);
                var output = new List<string[]>();
                for (int ri = 1; ri <= table.Count; ri++)
                {
                    var row = new List<string>(table[ri - 1]);
                    if (!(header && ri == 1))
                    {
                        string text = MigrateCore.Cell(table[ri - 1], col);
                        string v;
                        try
                        {
                            v = ConvertValue(text, kind, parameters);
                        }
                        catch (Exception e) when (MigrateCore.IsCaught(e))
                        {
                            if (onError == 0) throw MigrateCore.At(e, Num.Str(ri) + ":" + Num.Str(col));
                            v = onError == 2 ? text : "";
                        }
                        while (row.Count < col) row.Add("");
                        row[col - 1] = v;
                    }
                    output.Add(row.ToArray());
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertApplyColumn, new object[] { table, col, kind, parameters, options }))
            {
                throw;
            }
        }

        // ---- 桁あふれ・文字数あふれの検出
        private static int LimitArity(string k)
        {
            switch (k)
            {
                case "chars":
                case "cp932":
                case "utf8":
                    return 1;
                case "decimal":
                case "int":
                    return 2;
                default:
                    return -1;
            }
        }

        private sealed class Limit
        {
            public int Col;
            public string Kind;
            public int[] A;
        }

        private static List<Limit> PrepLimits(IList<string[]> limits)
        {
            if (limits.Count > MigrateCore.MaxCols) throw Fail.Range("範囲の外です", MigrateErrorCodes.TooManyRules);
            var output = new List<Limit>();
            for (int i = 1; i <= limits.Count; i++)
            {
                string[] r = limits[i - 1];
                string w = "limits:" + i.ToString(CultureInfo.InvariantCulture);
                if (r.Length < 3 || !MigrateCore.IsDig(r[0]) || r[0].Length > 4 || r[0][0] == '0'
                    || int.Parse(r[0], CultureInfo.InvariantCulture) > MigrateCore.MaxCols)
                    throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                string k = r[1];
                int arity = LimitArity(k);
                if (arity < 0 || r.Length != 2 + arity) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                for (int x = 2; x < r.Length; x++) if (!MigrateCore.IsDig(r[x]) || r[x].Length > 9) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                var a = new int[r.Length - 2];
                for (int x = 0; x < a.Length; x++) a[x] = int.Parse(r[x + 2], CultureInfo.InvariantCulture);
                if (arity == 1 && !(a[0] >= 1 && a[0] <= MigrateCore.MaxLen)) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                if (k == "decimal" && !(a[0] >= 1 && a[0] <= 38 && a[1] >= 0 && a[1] <= a[0])) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                if (k == "int" && !((a[0] == 8 || a[0] == 16 || a[0] == 32 || a[0] == 64) && (a[1] == 0 || a[1] == 1))) throw Fail.Invalid(w, "不正な値です", MigrateErrorCodes.BadLimitRow);
                output.Add(new Limit { Col = int.Parse(r[0], CultureInfo.InvariantCulture), Kind = k, A = a });
            }
            return output;
        }

        /// <summary>桁あふれ・文字数あふれのセルを探す</summary>
        public static List<string[]> FindOverflow(IList<string[]> table, IList<string[]> limits, string options)
        {
            try
            {
                Spec o = MigrateCore.ParseOpts(options, new[] { "header" });
                bool header = MigrateCore.OptInt(o, "header", 0, 1, 0) != 0;
                List<Limit> lim = PrepLimits(limits);
                MigrateCore.CheckTable(table);
                var output = new List<string[]>();
                for (int ri = 1; ri <= table.Count; ri++)
                {
                    if (header && ri == 1) continue;
                    string[] row = table[ri - 1];
                    foreach (Limit l in lim)
                    {
                        string t = MigrateCore.Cell(row, l.Col);
                        string k = l.Kind;
                        bool numeric = k == "decimal" || k == "int";
                        if (numeric && MigrateCore.IsBlank(t)) continue;
                        if (!numeric && t.Length == 0) continue;
                        if (!numeric)
                        {
                            int unit = k == "chars" ? 0 : (k == "cp932" ? 1 : 2);
                            int n;
                            try
                            {
                                n = MigrateCore.TextLength(t, unit);
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                output.Add(new[] { Num.Str(ri), Num.Str(l.Col), k, "-", Num.Str(l.A[0]) });
                                continue;
                            }
                            if (n > l.A[0]) output.Add(new[] { Num.Str(ri), Num.Str(l.Col), k, Num.Str(n), Num.Str(l.A[0]) });
                        }
                        else if (k == "decimal")
                        {
                            try
                            {
                                MigrateValue.FitDecimal(t, l.A[0], l.A[1], 0);      // 小数点以下は切り捨てて入るか（整数部の桁あふれ・読めない値を見る）
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                output.Add(new[] { Num.Str(ri), Num.Str(l.Col), k, t, Num.Str(l.A[0]) + "," + Num.Str(l.A[1]) });
                            }
                        }
                        else
                        {
                            try
                            {
                                MigrateValue.FitInt(t, l.A[0], l.A[1] == 1);
                            }
                            catch (Exception e) when (MigrateCore.IsCaught(e))
                            {
                                output.Add(new[] { Num.Str(ri), Num.Str(l.Col), k, t, (l.A[1] != 0 ? "s" : "u") + Num.Str(l.A[0]) });
                            }
                        }
                    }
                }
                return output;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, MigrateErrorCodes.LookConvertFindOverflow, new object[] { table, limits, options }))
            {
                throw;
            }
        }
    }
}
