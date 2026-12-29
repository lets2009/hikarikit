using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesText;
using MileageTechno.HikariKit.Migrate;
using NumberCheckDigits = MileageTechno.HikariKit.Number.CheckDigits;
using NumberPhone = MileageTechno.HikariKit.Number.PhoneNumbers;

namespace MileageTechno.HikariKit.Validate
{
    /// <summary>検査の種類の引数 1 つの仕様</summary>
    internal sealed class RP
    {
        public int Type;                // 0 整数・1 文字列（空は不可）・2 数・3 日付（YYYY-MM-DD）・4 マスク
        public long Lo, Hi;
        public bool HasDefault;
        public long Default;
    }

    /// <summary>検査の種類（規則）1 つ</summary>
    internal sealed class RuleDef
    {
        public RP[] Params;
        public bool IsList;     // in / notin（引数が 1 個以上の可変長）
        public int Code;
        public Func<string, object[], bool> Run;       // null は required
    }

    /// <summary>検査の種類（規則）による値の検査と、検査の定義の確認（関数 id <c>validate.rule.*</c>）</summary>
    public static class RuleCheck
    {
        private static RP I(long lo, long hi)
        {
            return new RP { Type = 0, Lo = lo, Hi = hi };
        }

        private static RP I(long lo, long hi, long d)
        {
            return new RP { Type = 0, Lo = lo, Hi = hi, HasDefault = true, Default = d };
        }

        private static readonly RP Sn = new RP { Type = 1 };
        private static readonly RP Dec = new RP { Type = 2 };
        private static readonly RP Dat = new RP { Type = 3 };
        private static readonly RP Msk = new RP { Type = 4 };

        private static int? LenOf(string v, int unit)
        {
            try
            {
                return MigrateCore.TextLength(v, unit);
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return null;
            }
        }

        internal static string DateIso(string v)
        {
            try
            {
                return DateText.ParseDate(MigrateCore.Strip(v)).ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return null;
            }
        }

        private static bool BoolOk(string v)
        {
            try
            {
                return MigrateCore.ParseBool(v).HasValue;
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return false;
            }
        }

        /// <summary>値を数として読んで bound と比べる。読めなければ false</summary>
        private static bool NumCmp(string v, DecNum bound, out int c)
        {
            c = 0;
            try
            {
                c = MigrateCore.DecCmp(MigrateCore.ReadNumber(v, 0), bound);
                return true;
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return false;
            }
        }

        private static readonly Dictionary<string, RuleDef> Rules = BuildRules();

        private static void Add(Dictionary<string, RuleDef> d, string name, RP[] ps, int code, Func<string, object[], bool> run, bool isList = false)
        {
            d[name] = new RuleDef { Params = ps, Code = code, Run = run, IsList = isList };
        }

        private static Dictionary<string, RuleDef> BuildRules()
        {
            var d = new Dictionary<string, RuleDef>(StringComparer.Ordinal);
            int maxLen = MigrateCore.MaxLen;
            Add(d, "required", new RP[0], 101, null);
            Add(d, "int", new RP[0], 111, (v, p) => ValueCheck.IsInteger(v));
            Add(d, "decimal", new[] { I(1, 38), I(0, 38) }, 112, (v, p) => ValueCheck.IsDecimal(v, (int)p[0], (int)p[1]));
            Add(d, "date", new[] { I(0, 2, 0) }, 113, (v, p) => ValueCheck.IsDate(v, (int)p[0]));
            Add(d, "time", new[] { I(0, 2, 0) }, 114, (v, p) => ValueCheck.IsTime(v, (int)p[0]));
            Add(d, "yearmonth", new RP[0], 115, (v, p) => ValueCheck.IsYearMonth(v));
            Add(d, "bool", new RP[0], 116, (v, p) => BoolOk(v));
            Add(d, "postal", new[] { I(0, 1, 0) }, 117, (v, p) => ValueCheck.IsPostal(v, (int)p[0]));
            Add(d, "phone", new RP[0], 118, (v, p) => NumberPhone.IsValidPhone(v));
            Add(d, "email", new[] { I(0, 1, 0) }, 119, (v, p) => ValueCheck.IsEmail(v, (int)p[0]));
            Add(d, "charset", new[] { I(1, 2047) }, 120, (v, p) => ValueCheck.IsCharset(v, (int)p[0]));
            Add(d, "cp932", new RP[0], 121, (v, p) => LenOf(v, 1).HasValue);
            Add(d, "mynumber", new RP[0], 131, (v, p) => NumberCheckDigits.IsValidMyNumber(v));
            Add(d, "corpno", new RP[0], 132, (v, p) => NumberCheckDigits.IsValidCorporateNumber(v));
            Add(d, "invoice", new RP[0], 133, (v, p) => NumberCheckDigits.IsValidInvoiceNumber(v));
            Add(d, "gtin", new RP[0], 134, (v, p) => NumberCheckDigits.IsValidGtin(v));
            Add(d, "luhn", new RP[0], 135, (v, p) => NumberCheckDigits.IsValidLuhn(v));
            Add(d, "maxlen", new[] { I(0, maxLen), I(0, 2, 0) }, 141, (v, p) =>
            {
                int? n = LenOf(v, (int)p[1]);
                return n.HasValue && n.Value <= (int)p[0];
            });
            Add(d, "minlen", new[] { I(0, maxLen), I(0, 2, 0) }, 142, (v, p) =>
            {
                int? n = LenOf(v, (int)p[1]);
                return n.HasValue && n.Value >= (int)p[0];
            });
            Add(d, "len", new[] { I(0, maxLen), I(0, 2, 0) }, 143, (v, p) =>
            {
                int? n = LenOf(v, (int)p[1]);
                return n.HasValue && n.Value == (int)p[0];
            });
            Add(d, "min", new[] { Dec }, 151, (v, p) =>
            {
                int c;
                return NumCmp(v, (DecNum)p[0], out c) && (c == 0 || c == 1);
            });
            Add(d, "max", new[] { Dec }, 152, (v, p) =>
            {
                int c;
                return NumCmp(v, (DecNum)p[0], out c) && (c == -1 || c == 0);
            });
            Add(d, "datemin", new[] { Dat }, 153, (v, p) =>
            {
                string iso = DateIso(v);
                return iso != null && string.CompareOrdinal(iso, (string)p[0]) >= 0;
            });
            Add(d, "datemax", new[] { Dat }, 154, (v, p) =>
            {
                string iso = DateIso(v);
                return iso != null && string.CompareOrdinal(iso, (string)p[0]) <= 0;
            });
            Add(d, "mask", new[] { Msk }, 161, (v, p) => ValueCheck.MatchesMask(v, (string)p[0]));
            Add(d, "prefix", new[] { Sn }, 162, (v, p) => v.StartsWith((string)p[0], StringComparison.Ordinal));
            Add(d, "suffix", new[] { Sn }, 163, (v, p) => v.EndsWith((string)p[0], StringComparison.Ordinal));
            Add(d, "in", new RP[0], 171, (v, p) => Array.IndexOf(p, v) >= 0, true);
            Add(d, "notin", new RP[0], 172, (v, p) => Array.IndexOf(p, v) < 0, true);
            return d;
        }

        internal static RuleDef Find(string kind)
        {
            RuleDef r;
            return Rules.TryGetValue(kind, out r) ? r : null;
        }

        internal static object[] NormRuleParams(string kind, IList<string> parameters)
        {
            RuleDef rd = Find(kind);
            if (rd == null) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.UnknownRule);
            if (rd.IsList)
            {
                if (parameters.Count == 0) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                var l = new object[parameters.Count];
                for (int k = 0; k < l.Length; k++) l[k] = parameters[k];
                return l;
            }
            RP[] spec = rd.Params;
            if (parameters.Count > spec.Length) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
            var output = new object[spec.Length];
            for (int i = 0; i < spec.Length; i++)
            {
                RP sp = spec[i];
                if (i >= parameters.Count)
                {
                    if (sp.Type == 0 && sp.HasDefault)
                    {
                        output[i] = (int)sp.Default;
                        continue;
                    }
                    throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                }
                string p = parameters[i];
                if (sp.Type == 2) output[i] = MigrateCore.ReadNumber(p, 0);
                else if (sp.Type == 3)
                {
                    int y, m, dd;
                    if (!ValueCheck.DateParts(p, "-", out y, out m, out dd)) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                    output[i] = p;
                }
                else if (sp.Type == 4)
                {
                    ValueCheck.MaskParse(p);
                    if (p.Length == 0) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadMask);
                    output[i] = p;
                }
                else if (sp.Type == 0)
                {
                    if (!MigrateCore.IsDig(p) || p.Length > 9) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                    long v = long.Parse(p, CultureInfo.InvariantCulture);
                    if (v < sp.Lo || v > sp.Hi) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                    output[i] = (int)v;
                }
                else
                {
                    if (p.Length == 0) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
                    output[i] = p;
                }
            }
            if (kind == "decimal" && (int)output[1] > (int)output[0]) throw Fail.Invalid(null, "不正な値です", ValidateErrorCodes.BadRuleParam);
            return output;
        }

        internal static bool RunRule(string kind, string v, object[] p)
        {
            return Find(kind).Run(v, p);
        }

        /// <summary>規則を 1 つ走らせる。検査の部品が日付・規格の誤りを投げたら不合格（false）</summary>
        [System.Diagnostics.CodeAnalysis.ExcludeFromCodeCoverage] // 各規則の引数は NormRuleParams で検査済みで、部品は投げない守り（正解表では起こせない）
        internal static bool RunRuleSafe(string kind, string v, object[] p)
        {
            try
            {
                return RunRule(kind, v, p);
            }
            catch (Exception e) when (MigrateCore.IsCaught(e))
            {
                return false;
            }
        }

        /// <summary>規則の定義の表（列 → 規則の並び）</summary>
        internal sealed class ColRule
        {
            public string Kind;
            public object[] Params;
        }

        internal static SortedDictionary<int, List<ColRule>> PrepRules(IList<string[]> rules)
        {
            if (rules.Count > 10000) throw Fail.Range("範囲の外です", ValidateErrorCodes.TooManyRules);
            var cols = new SortedDictionary<int, List<ColRule>>();
            for (int i = 1; i <= rules.Count; i++)
            {
                string[] r = rules[i - 1];
                string w = "rules:" + i.ToString(CultureInfo.InvariantCulture);
                if (r.Length < 2 || !MigrateCore.IsDig(r[0]) || r[0].Length > 4 || r[0][0] == '0'
                    || int.Parse(r[0], CultureInfo.InvariantCulture) > MigrateCore.MaxCols)
                    throw Fail.Invalid(w, "不正な値です", ValidateErrorCodes.BadRuleRow);
                object[] p;
                try
                {
                    var rest = new List<string>();
                    for (int k = 2; k < r.Length; k++) rest.Add(r[k]);
                    p = NormRuleParams(r[1], rest);
                }
                catch (Exception e) when (MigrateCore.IsCaught(e))
                {
                    // !INVALID の誤りは番号を引き継ぐ。!RANGE・!PARSE は種類が変わるので、この行の番号にする
                    throw Fail.Invalid(w, errorCode: MigrateCore.KindIsInvalid(e) ? MigrateCore.ErrorCodeOf(e) : ValidateErrorCodes.BadRuleRow);
                }
                int col = int.Parse(r[0], CultureInfo.InvariantCulture);
                List<ColRule> l;
                if (!cols.TryGetValue(col, out l)) cols[col] = l = new List<ColRule>();
                l.Add(new ColRule { Kind = r[1], Params = p });
            }
            return cols;
        }

        /// <summary>理由の番号と日本語の一覧（番号|理由）</summary>
        public static List<string[]> Reasons()
        {
            var output = new List<string[]>();
            foreach (int k in ReasonTable.Codes()) output.Add(new[] { ReasonTable.Str(k), ReasonTable.Get(k) });
            return output;
        }

        /// <summary>値を検査の種類 1 つで調べる（0 なら合格、外れたら理由の番号）</summary>
        public static int CheckValue(string text, string kind, IList<string> parameters)
        {
            try
            {
                object[] p = NormRuleParams(kind, parameters);
                if (kind == "required") return MigrateCore.Strip(text).Length == 0 ? 101 : 0;
                if (MigrateCore.Strip(text).Length == 0) return 0;
                return RunRuleSafe(kind, text, p) ? 0 : Find(kind).Code;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookRuleCheckValue, new object[] { text, kind, parameters }))
            {
                throw;
            }
        }

        /// <summary>検査の定義の誤りを調べる（規則の数を返す）</summary>
        public static int CheckRules(IList<string[]> rules)
        {
            try
            {
                PrepRules(rules);
                return rules.Count;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, ValidateErrorCodes.LookRuleCheckRules, new object[] { rules }))
            {
                throw;
            }
        }
    }
}
