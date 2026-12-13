#if HAS_MIGRATE
using System.Collections.Generic;
using MileageTechno.HikariKit.Migrate;

namespace HikariKitRunner
{
    internal static class MigrateFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "migrate.convert.apply", "table table string", "table",
                a => MigrateConvert.Apply(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "migrate.convert.apply_column", "table int string list:string string", "table",
                a => MigrateConvert.ApplyColumn(ListArgs.Table(a[0]), (int)a[1], (string)a[2], ListArgs.Strings(a[3]), (string)a[4]));
            Program.Add(t, "migrate.convert.check_defs", "table int", "int", a => MigrateConvert.CheckDefs(ListArgs.Table(a[0]), (int)a[1]));
            Program.Add(t, "migrate.convert.errors", "table table string", "table",
                a => MigrateConvert.Errors(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "migrate.convert.find_overflow", "table table string", "table",
                a => MigrateConvert.FindOverflow(ListArgs.Table(a[0]), ListArgs.Table(a[1]), (string)a[2]));
            Program.Add(t, "migrate.convert.kinds", "", "list:string", a => MigrateConvert.Kinds());
            Program.Add(t, "migrate.convert.value", "string string list:string", "string",
                a => MigrateConvert.Value((string)a[0], (string)a[1], ListArgs.Strings(a[2])));
            Program.Add(t, "migrate.value.fit_decimal", "string int int enum", "string",
                a => MigrateValue.FitDecimal((string)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "migrate.value.fit_int", "string int bool", "string", a => MigrateValue.FitInt((string)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "migrate.value.fit_text", "string int enum enum", "string",
                a => MigrateValue.FitText((string)a[0], (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "migrate.value.is_blank", "string", "bool", a => MigrateValue.IsBlank((string)a[0]));
            Program.Add(t, "migrate.value.length", "string enum", "int", a => MigrateValue.Length((string)a[0], (int)a[1]));
            Program.Add(t, "migrate.value.pad", "string int string enum", "string",
                a => MigrateValue.Pad((string)a[0], (int)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "migrate.value.parse_bool", "string", "bool", a => MigrateValue.ParseBool((string)a[0]));
            Program.Add(t, "migrate.value.parse_number", "string enum", "string", a => MigrateValue.ParseNumber((string)a[0], (int)a[1]));
            Program.Add(t, "migrate.value.set_scale", "string int enum", "string", a => MigrateValue.SetScale((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "migrate.value.split_part", "string string int", "string", a => MigrateValue.SplitPart((string)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "migrate.value.substr", "string int int", "string", a => MigrateValue.Substr((string)a[0], (int)a[1], (int)a[2]));
        }
    }
}
#endif
