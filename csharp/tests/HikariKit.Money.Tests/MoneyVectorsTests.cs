using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Money.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/money_*.tsv）で照合する</summary>
    public class MoneyVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "money_round.tsv"))) return p;
                dir = dir.Parent;
            }
            throw new DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください");
        }

        /// <summary>コメント（#）と見出しを除いた行。タブで分け、末尾の空の列も残す</summary>
        private static List<string[]> Read(string name)
        {
            var rows = new List<string[]>();
            bool header = true;
            foreach (string line in File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8))
            {
                if (line.StartsWith("#", StringComparison.Ordinal)) continue;
                if (header) { header = false; continue; }
                rows.Add(line.Split('\t'));
            }
            return rows;
        }

        private static string Run(Func<object> f)
        {
            try
            {
                return Convert.ToString(f(), CultureInfo.InvariantCulture);
            }
            catch (HikariKitMoneyException)
            {
                return "!INVALID";
            }
        }

        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got) ng.Add(label + " 期待=" + expect + " 結果=" + got);
        }

        private static long L(string s) { return long.Parse(s, CultureInfo.InvariantCulture); }

        private static int I(string s) { return int.Parse(s, CultureInfo.InvariantCulture); }

        private static void Empty(List<string> ng)
        {
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 端数処理()
        {
            var ng = new List<string>();
            var rows = Read("money_round.tsv");
            Assert.NotEmpty(rows);
            foreach (string[] r in rows)
            {
                for (int m = 0; m < 4; m++)
                {
                    Rounding mode = Tax.RoundingOfCode(m);
                    Check(ng, r[2 + m], Run(() => Tax.Round(L(r[0]), L(r[1]), mode)), "round " + r[0] + "/" + r[1] + " " + mode);
                }
            }
            Empty(ng);
        }

        [Fact]
        public void 外税()
        {
            var ng = new List<string>();
            var rows = Read("money_tax.tsv");
            Assert.NotEmpty(rows);
            foreach (string[] r in rows)
            {
                for (int m = 0; m < 4; m++)
                {
                    Rounding mode = Tax.RoundingOfCode(m);
                    long net = L(r[0]);
                    int rate = I(r[1]);
                    Check(ng, r[2 + m], Run(() => Tax.TaxOfNet(net, rate, mode)), "tax " + net + " " + rate + "% " + mode);
                    if (!r[2 + m].StartsWith("!", StringComparison.Ordinal))
                    {
                        Check(ng, (net + L(r[2 + m])).ToString(CultureInfo.InvariantCulture),
                            Run(() => Tax.GrossOfNet(net, rate, mode)), "gross " + net);
                    }
                }
            }
            Empty(ng);
        }

        [Fact]
        public void 内税()
        {
            var ng = new List<string>();
            var rows = Read("money_tax_included.tsv");
            Assert.NotEmpty(rows);
            foreach (string[] r in rows)
            {
                for (int m = 0; m < 4; m++)
                {
                    Rounding mode = Tax.RoundingOfCode(m);
                    long gross = L(r[0]);
                    int rate = I(r[1]);
                    Check(ng, r[2 + m], Run(() => Tax.TaxInGross(gross, rate, mode)), "taxIn " + gross + " " + rate + "% " + mode);
                    if (!r[2 + m].StartsWith("!", StringComparison.Ordinal))
                    {
                        Check(ng, (gross - L(r[2 + m])).ToString(CultureInfo.InvariantCulture),
                            Run(() => Tax.NetOfGross(gross, rate, mode)), "net " + gross);
                    }
                }
            }
            Empty(ng);
        }

        [Fact]
        public void インボイス()
        {
            var ng = new List<string>();
            var rows = Read("money_invoice.tsv");
            Assert.NotEmpty(rows);
            foreach (string[] r in rows)
            {
                var lines = new List<Tax.Line>();
                foreach (string p in r[0].Split(';'))
                {
                    if (p.Length == 0) continue;
                    string[] x = p.Split(':');
                    lines.Add(new Tax.Line(I(x[0]), L(x[1])));
                }
                bool inclusive = r[1] == "1";
                Rounding mode = Tax.RoundingOfCode(I(r[2]));
                Check(ng, r[3], Run(() =>
                {
                    var parts = new List<string>();
                    foreach (Tax.RateTotal t in Tax.Invoice(lines, inclusive, mode))
                    {
                        parts.Add(t.Rate + ":" + t.Net + ":" + t.Tax + ":" + t.Gross);
                    }
                    return string.Join(";", parts);
                }), "invoice [" + r[0] + "] inclusive=" + r[1] + " mode=" + r[2]);
            }
            Empty(ng);
        }

        [Fact]
        public void 漢数字と大字()
        {
            var ng = new List<string>();
            var rows = Read("money_kanji.tsv");
            Assert.NotEmpty(rows);
            foreach (string[] r in rows)
            {
                long n = L(r[0]);
                Check(ng, r[1], Run(() => KanjiNumbers.ToKanji(n)), "kanji " + n);
                Check(ng, r[2], Run(() => KanjiNumbers.ToDaiji(n)), "daiji " + n);
                Check(ng, r[3], Run(() => KanjiNumbers.ReceiptAmount(n)), "receipt " + n);
            }
            var commas = Read("money_commas.tsv");
            Assert.NotEmpty(commas);
            foreach (string[] r in commas)
            {
                Check(ng, r[1], Run(() => KanjiNumbers.WithCommas(L(r[0]))), "commas " + r[0]);
            }
            Empty(ng);
        }

        [Fact]
        public void その他()
        {
            Assert.Throws<HikariKitMoneyException>(() => Tax.RoundingOfCode(4));
            Assert.Throws<HikariKitMoneyException>(() => Tax.RoundingOfCode(-1));
            Assert.Throws<HikariKitMoneyException>(() => Tax.Round(1, 0, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => Tax.Round(1, 2, (Rounding)9));
            Assert.Throws<HikariKitMoneyException>(() => Tax.Round(long.MinValue, 2, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => KanjiNumbers.WithCommas(long.MinValue));
            Assert.Equal(-2, Tax.Round(-3, 2, Rounding.HalfUp));
            Assert.Equal(-1, Tax.Round(-3, 2, Rounding.Down));
            Assert.Equal(2, Tax.Round(5, 2, Rounding.HalfEven));
            Assert.Equal(4, Tax.Round(7, 2, Rounding.HalfEven));
            // 端数処理の境目: 大きな数でも桁あふれしない
            Assert.Equal(long.MaxValue / 2 + 1, Tax.Round(long.MaxValue, 2, Rounding.HalfUp));
            // 金額の上限
            Assert.Equal(0, Tax.TaxOfNet(0, 10, Rounding.Down));
            Assert.Equal(Tax.Limit - 1, Tax.NetOfGross(Tax.Limit - 1, 0, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => Tax.TaxOfNet(Tax.Limit, 10, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => Tax.TaxOfNet(-Tax.Limit, 10, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => Tax.TaxOfNet(100, 101, Rounding.Down));
            Assert.Throws<HikariKitMoneyException>(() => Tax.TaxInGross(100, -1, Rounding.Down));
            Assert.Equal("9,999,999,999,999,999", KanjiNumbers.WithCommas(9999999999999999L));
        }
    }
}
