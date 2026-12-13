#if HAS_MONEY
using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Money;

namespace HikariKitRunner
{
    internal static class MoneyFuncs
    {
        private static Rounding Mode(object code)
        {
            return (Rounding)Values.Enum(code, 0, 1, 2, 3);
        }

        private static object Invoice(object[] a)
        {
            Rounding md = Mode(a[2]);          // 列挙の番号が先（docs/boundary-rules.md の 4）
            var lines = new List<Tax.Line>();
            foreach (string[] r in (List<string[]>)a[0])   // 行の順に: 列の数（!PROTOCOL）→ 欄の中身（!INVALID）
            {
                if (r.Length != 2) throw new ProtocolException("行は 税率|金額 の 2 列です");
                long rate = Values.Cell(r[0], "税率");
                long amount = Values.Cell(r[1], "金額");
                // 税率の範囲の検査は製品（Tax.Invoice）に任せる。int に入らない値は範囲外の印（101）にする
                lines.Add(new Tax.Line(rate < 0 || rate > 100 ? 101 : (int)rate, amount));
            }
            var rows = new List<string[]>();
            foreach (Tax.RateTotal x in Tax.Invoice(lines, (bool)a[1], md))
                rows.Add(Values.Row(x.Rate, x.Net, x.Tax, x.Gross));
            return rows;
        }

        public static void Register(Dictionary<string, Fn> t)
        {
            Program.Add(t, "money.tax.round", "long long enum", "long", a => Tax.Round((long)a[0], (long)a[1], Mode(a[2])));
            Program.Add(t, "money.tax.tax_of_net", "long int enum", "long", a => Tax.TaxOfNet((long)a[0], (int)a[1], Mode(a[2])));
            Program.Add(t, "money.tax.gross_of_net", "long int enum", "long", a => Tax.GrossOfNet((long)a[0], (int)a[1], Mode(a[2])));
            Program.Add(t, "money.tax.tax_in_gross", "long int enum", "long", a => Tax.TaxInGross((long)a[0], (int)a[1], Mode(a[2])));
            Program.Add(t, "money.tax.net_of_gross", "long int enum", "long", a => Tax.NetOfGross((long)a[0], (int)a[1], Mode(a[2])));
            Program.Add(t, "money.tax.invoice", "table bool enum", "table", Invoice);
            Program.Add(t, "money.kanji_numbers.to_kanji", "long", "string", a => KanjiNumbers.ToKanji((long)a[0]));
            Program.Add(t, "money.kanji_numbers.to_daiji", "long", "string", a => KanjiNumbers.ToDaiji((long)a[0]));
            Program.Add(t, "money.kanji_numbers.receipt_amount", "long", "string", a => KanjiNumbers.ReceiptAmount((long)a[0]));
            Program.Add(t, "money.kanji_numbers.with_commas", "long", "string", a => KanjiNumbers.WithCommas((long)a[0]));
        }
    }
}
#endif
