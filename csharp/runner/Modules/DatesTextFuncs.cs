#if HAS_DATESTEXT
using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.DatesText;

namespace HikariKitRunner
{
    internal static class DatesTextFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "dates.text.parse_date", "string", "date", a => DateText.ParseDate((string)a[0]));
            Program.Add(t, "dates.text.format_date", "date string", "string", a => DateText.FormatDate((DateTime)a[0], (string)a[1]));
            Program.Add(t, "dates.text.format_range", "date date enum", "string",
                a => DateText.FormatRange((DateTime)a[0], (DateTime)a[1], (int)a[2]));
            Program.Add(t, "dates.text.parse_year_month", "string", "string", a => DateText.ParseYearMonth((string)a[0]));
            Program.Add(t, "dates.text.format_year_month", "string enum", "string", a => DateText.FormatYearMonth((string)a[0], (int)a[1]));
        }
    }
}
#endif
