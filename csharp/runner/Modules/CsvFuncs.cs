#if HAS_CSV
using System.Collections.Generic;
using MileageTechno.HikariKit.Csv;

namespace HikariKitRunner
{
    internal static class CsvFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "csv.line.quote_field", "string enum enum", "string", a => Line.QuoteField((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "csv.line.neutralize_formula", "string bool", "string", a => Line.NeutralizeFormula((string)a[0], (bool)a[1]));
            Program.Add(t, "csv.line.parse_record", "string enum", "table", a => Line.ParseRecord((string)a[0], (int)a[1]));
            Program.Add(t, "csv.line.format_record", "table enum enum", "string", a => Line.FormatRecord(ListArgs.Table(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "csv.sheet.parse", "string enum bool", "table", a => Sheet.Parse((string)a[0], (int)a[1], (bool)a[2]));
            Program.Add(t, "csv.sheet.format", "table enum enum enum int", "string", a => Sheet.Format(ListArgs.Table(a[0]), (int)a[1], (int)a[2], (int)a[3], (int)a[4]));
            Program.Add(t, "csv.sheet.detect_delimiter", "string", "int", a => Sheet.DetectDelimiter((string)a[0]));
            Program.Add(t, "csv.sheet.record_count", "string enum", "long", a => Sheet.RecordCount((string)a[0], (int)a[1]));
            Program.Add(t, "csv.sheet.column_counts", "string enum", "list:int", a => Sheet.ColumnCounts((string)a[0], (int)a[1]));
            Program.Add(t, "csv.sheet.check_columns", "string enum long", "long", a => Sheet.CheckColumns((string)a[0], (int)a[1], (long)a[2]));
            Program.Add(t, "csv.sheet.get_cell", "string enum long long", "string", a => Sheet.GetCell((string)a[0], (int)a[1], (long)a[2], (long)a[3]));
            Program.Add(t, "csv.cell.column_to_number", "string", "int", a => Cell.ColumnToNumber((string)a[0]));
            Program.Add(t, "csv.cell.number_to_column", "long", "string", a => Cell.NumberToColumn((long)a[0]));
            Program.Add(t, "csv.cell.parse_ref", "string", "list:int", a => Cell.ParseRef((string)a[0]));
            Program.Add(t, "csv.cell.format_ref", "long long enum", "string", a => Cell.FormatRef((long)a[0], (long)a[1], (int)a[2]));
            Program.Add(t, "csv.cell.parse_range", "string", "list:int", a => Cell.ParseRange((string)a[0]));
        }
    }
}
#endif
