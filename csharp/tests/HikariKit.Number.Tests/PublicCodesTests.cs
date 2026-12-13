using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Number.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/code_*.tsv）で照合する</summary>
    public class PublicCodesTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "code_lg.tsv"))) return p;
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

        private static string Run(Func<int> f)
        {
            try
            {
                return f().ToString(CultureInfo.InvariantCulture);
            }
            catch (HikariKitNumberException)
            {
                return "!INVALID";
            }
        }

        private static string B(bool v)
        {
            return v ? "1" : "0";
        }

        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got) ng.Add(label + " 期待=" + expect + " 結果=" + got);
        }

        private static void AssertNone(List<string> ng)
        {
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 地方公共団体コード()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("code_lg.tsv"))
            {
                Check(ng, r[1], B(PublicCodes.IsValidLocalGovernmentCode(r[0])), "lg [" + r[0] + "]");
                n++;
            }
            foreach (string[] r in Read("code_lg_check.tsv"))
            {
                string body = r[0];
                Check(ng, r[1], Run(() => PublicCodes.LocalGovernmentCodeCheckDigit(body)), "lg cd [" + body + "]");
            }
            Assert.True(n > 1900);
            AssertNone(ng);
        }

        [Fact]
        public void 学校コード()
        {
            var ng = new List<string>();
            foreach (string[] r in Read("code_school.tsv"))
            {
                Check(ng, r[1], B(PublicCodes.IsValidSchoolCode(r[0])), "school strict [" + r[0] + "]");
                Check(ng, r[2], B(PublicCodes.IsValidSchoolCode(r[0], true)), "school lenient [" + r[0] + "]");
            }
            foreach (string[] r in Read("code_school_check.tsv"))
            {
                string body = r[0];
                Check(ng, r[1], Run(() => PublicCodes.SchoolCodeCheckDigit(body)), "school cd [" + body + "]");
            }
            AssertNone(ng);
        }

        [Fact]
        public void 保険者番号と都道府県()
        {
            var ng = new List<string>();
            foreach (string[] r in Read("code_insurer.tsv"))
            {
                Check(ng, r[1], B(PublicCodes.IsValidInsurerNumber(r[0])), "insurer [" + r[0] + "]");
            }
            foreach (string[] r in Read("code_prefecture.tsv"))
            {
                string got = PublicCodes.PrefectureName(r[0]);
                Check(ng, r[1], got ?? "!INVALID", "pref [" + r[0] + "]");
            }
            Check(ng, "!INVALID", Run(() => PublicCodes.InsurerNumberCheckDigit("011300")), "insurer cd 6");
            Check(ng, "2", Run(() => PublicCodes.InsurerNumberCheckDigit("0113001")), "insurer cd");
            AssertNone(ng);
        }

        [Fact]
        public void Nullは偽または例外()
        {
            Assert.Null(PublicCodes.PrefectureName(null));
            Assert.False(PublicCodes.IsValidLocalGovernmentCode(null));
            Assert.False(PublicCodes.IsValidSchoolCode(null, true));
            Assert.False(PublicCodes.IsValidInsurerNumber(null));
            Assert.Throws<HikariKitNumberException>(() => PublicCodes.LocalGovernmentCodeCheckDigit(null));
            Assert.Throws<HikariKitNumberException>(() => PublicCodes.SchoolCodeCheckDigit(null));
            Assert.Throws<HikariKitNumberException>(() => PublicCodes.InsurerNumberCheckDigit(null));
            // 検査数字の計算は形だけを見る（都道府県番号 48 の資料の例も計算できる）
            Assert.InRange(PublicCodes.SchoolCodeCheckDigit("B14821234567"), 0, 9);
        }
    }
}
