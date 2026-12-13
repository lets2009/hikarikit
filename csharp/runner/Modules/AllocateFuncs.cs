#if HAS_ALLOCATE
using System.Collections.Generic;
using MileageTechno.HikariKit.Allocate;

namespace HikariKitRunner
{
    internal static class AllocateFuncs
    {
        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "allocate.split.by_ratio", "long list:long enum", "list:long", a => Split.ByRatio((long)a[0], ListArgs.Longs(a[1]), (int)a[2]));
            Program.Add(t, "allocate.split.equal", "long int enum", "list:long", a => Split.Equal((long)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "allocate.split.discount", "list:long long enum", "list:long", a => Split.Discount(ListArgs.Longs(a[0]), (long)a[1], (int)a[2]));
            Program.Add(t, "allocate.split.tax_to_lines", "list:long int enum enum", "table",
                a => Split.TaxToLines(ListArgs.Longs(a[0]), (int)a[1], (int)a[2], (int)a[3]));
            Program.Add(t, "allocate.price.line_total", "string string enum", "long", a => Price.LineTotal((string)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "allocate.price.apply_rate", "long string enum", "long", a => Price.ApplyRate((long)a[0], (string)a[1], (int)a[2]));
            Program.Add(t, "allocate.price.discount", "long enum string enum", "long", a => Price.Discount((long)a[0], (int)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "allocate.price.margin_to_markup", "string int enum", "string", a => Price.MarginToMarkup((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "allocate.price.markup_to_margin", "string int enum", "string", a => Price.MarkupToMargin((string)a[0], (int)a[1], (int)a[2]));
            Program.Add(t, "allocate.price.price_from_cost", "long enum string enum", "long", a => Price.PriceFromCost((long)a[0], (int)a[1], (string)a[2], (int)a[3]));
            Program.Add(t, "allocate.average.weighted", "list:string list:string int enum", "string",
                a => Average.Weighted(ListArgs.Strings(a[0]), ListArgs.Strings(a[1]), (int)a[2], (int)a[3]));
            Program.Add(t, "allocate.average.moving", "table int enum", "table", a => Average.Moving(ListArgs.Table(a[0]), (int)a[1], (int)a[2]));
            Program.Add(t, "allocate.average.total", "table string int enum", "list:string",
                a => Average.Total(ListArgs.Table(a[0]), (string)a[1], (int)a[2], (int)a[3]));
        }
    }
}
#endif
