#if HAS_VALIDATE
using System.Collections.Generic;
using MileageTechno.HikariKit.Validate;

namespace HikariKitRunner
{
    internal static class ValidateFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "validate.rule.check_rules", "table", "int", a => RuleCheck.CheckRules(ListArgs.Table(a[0])));
            Program.Add(t, "validate.rule.check_value", "string string list:string", "int",
                a => RuleCheck.CheckValue((string)a[0], (string)a[1], ListArgs.Strings(a[2])));
            Program.Add(t, "validate.rule.reasons", "", "table", a => RuleCheck.Reasons());
            Program.Add(t, "validate.table.check", "table table string", "table",
                a => TableCheck.Check(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "validate.table.check_ref", "table list:string table list:string string", "table",
                a => TableCheck.CheckRef(ListArgs.Table(a[0]), ListArgs.Strings(a[1]), ListArgs.Table(a[2]), ListArgs.Strings(a[3]), (string)a[4]));
            Program.Add(t, "validate.table.check_rows", "table table string", "table",
                a => TableCheck.CheckRows(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "validate.table.check_sum", "table table string", "table",
                a => TableCheck.CheckSum(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "validate.table.find_duplicates", "table list:string string", "table",
                a => TableCheck.FindDuplicates(ListArgs.Table(a[0]), ListArgs.Strings(a[1]), (string)a[2]));
            Program.Add(t, "validate.table.summary", "table", "table", a => TableCheck.Summary(ListArgs.Table(a[0])));
            Program.Add(t, "validate.value.compare_decimal", "string string", "int", a => ValueCheck.CompareDecimal((string)a[0], (string)a[1]));
            Program.Add(t, "validate.value.is_charset", "string int", "bool", a => ValueCheck.IsCharset((string)a[0], (int)a[1]));
            Program.Add(t, "validate.value.is_date", "string enum", "bool", a => ValueCheck.IsDate((string)a[0], (int)a[1]));
            Program.Add(t, "validate.value.is_decimal", "string int int", "bool", a => ValueCheck.IsDecimal((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "validate.value.is_email", "string enum", "bool", a => ValueCheck.IsEmail((string)a[0], (int)a[1]));
            Program.Add(t, "validate.value.is_integer", "string", "bool", a => ValueCheck.IsInteger((string)a[0]));
            Program.Add(t, "validate.value.is_postal", "string enum", "bool", a => ValueCheck.IsPostal((string)a[0], (int)a[1]));
            Program.Add(t, "validate.value.is_time", "string enum", "bool", a => ValueCheck.IsTime((string)a[0], (int)a[1]));
            Program.Add(t, "validate.value.is_year_month", "string", "bool", a => ValueCheck.IsYearMonth((string)a[0]));
            Program.Add(t, "validate.value.matches_mask", "string string", "bool", a => ValueCheck.MatchesMask((string)a[0], (string)a[1]));
        }
    }
}
#endif
