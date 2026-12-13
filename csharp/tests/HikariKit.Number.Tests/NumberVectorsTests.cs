using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Number.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/number_*.tsv）で照合する</summary>
    public class NumberVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "number_valid.tsv"))) return p;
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

        private static bool Valid(string kind, string s)
        {
            switch (kind)
            {
                case "mynumber": return CheckDigits.IsValidMyNumber(s);
                case "corporate": return CheckDigits.IsValidCorporateNumber(s);
                case "invoice": return CheckDigits.IsValidInvoiceNumber(s);
                case "gtin": return CheckDigits.IsValidGtin(s);
                case "luhn": return CheckDigits.IsValidLuhn(s);
                default: throw new ArgumentException(kind);
            }
        }

        private static string Check(string kind, string body)
        {
            try
            {
                int v;
                switch (kind)
                {
                    case "mynumber": v = CheckDigits.MyNumberCheckDigit(body); break;
                    case "corporate": v = CheckDigits.CorporateNumberCheckDigit(body); break;
                    case "gtin": v = CheckDigits.GtinCheckDigit(body); break;
                    case "luhn": v = CheckDigits.LuhnCheckDigit(body); break;
                    default: throw new ArgumentException(kind);
                }
                return v.ToString(CultureInfo.InvariantCulture);
            }
            catch (HikariKitNumberException)
            {
                return "!INVALID";
            }
        }

        private static string Fmt(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitNumberException)
            {
                return "!INVALID";
            }
        }

        private static void AssertNone(List<string> ng)
        {
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 番号の検査()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("number_valid.tsv"))
            {
                string got = Valid(r[0], r[1]) ? "1" : "0";
                if (got != r[2]) ng.Add(r[0] + " [" + r[1] + "] 期待=" + r[2] + " 結果=" + got);
                n++;
            }
            Assert.True(n > 0);
            AssertNone(ng);
        }

        [Fact]
        public void 検査用数字の計算()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("number_check.tsv"))
            {
                string got = Check(r[0], r[1]);
                if (got != r[2]) ng.Add(r[0] + " [" + r[1] + "] 期待=" + r[2] + " 結果=" + got);
                n++;
            }
            Assert.True(n > 0);
            AssertNone(ng);
        }

        [Fact]
        public void 正規化()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("number_normalize.tsv"))
            {
                string got = CheckDigits.Normalize(r[0]);
                if (got != r[1]) ng.Add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
                n++;
            }
            Assert.True(n > 0);
            AssertNone(ng);
        }

        [Fact]
        public void 電話番号()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("number_phone.tsv"))
            {
                string got = Fmt(() => PhoneNumbers.FormatPhone(r[0]));
                if (got != r[1]) ng.Add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
                if (PhoneNumbers.IsValidPhone(r[0]) == r[1].StartsWith("!", StringComparison.Ordinal))
                {
                    ng.Add("IsValidPhone [" + r[0] + "]");
                }
                n++;
            }
            Assert.True(n > 400);
            AssertNone(ng);
        }

        [Fact]
        public void 郵便番号()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("number_postal.tsv"))
            {
                string got = Fmt(() => PhoneNumbers.FormatPostalCode(r[0]));
                if (got != r[1]) ng.Add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);
                n++;
            }
            Assert.True(n > 0);
            AssertNone(ng);
        }

        [Fact]
        public void Nullは偽()
        {
            Assert.False(CheckDigits.IsValidMyNumber(null));
            Assert.False(CheckDigits.IsValidCorporateNumber(null));
            Assert.False(CheckDigits.IsValidInvoiceNumber(null));
            Assert.False(CheckDigits.IsValidGtin(null));
            Assert.False(CheckDigits.IsValidLuhn(null));
            Assert.Null(CheckDigits.Normalize(null));
            Assert.False(PhoneNumbers.IsValidPhone(null));
            Assert.Throws<HikariKitNumberException>(() => PhoneNumbers.FormatPostalCode(null));
            Assert.True(CheckDigits.IsValidInvoiceNumber(CheckDigits.Normalize("Ｔ７０００－０１２０－５０００２")));
        }
    }
}
