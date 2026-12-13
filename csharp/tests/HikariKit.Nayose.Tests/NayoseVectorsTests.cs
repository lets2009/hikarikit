using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Nayose.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/nayose_*.tsv）で照合する</summary>
    public class NayoseVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "nayose_text.tsv"))) return p;
                dir = dir.Parent;
            }
            throw new DirectoryNotFoundException("tests/vectors が見つかりません。環境変数 HIKARIKIT_VECTORS で指定してください");
        }

        /// <summary>コメント（#）・空行・見出しを除いた行。タブで分け、末尾の空の列も残す</summary>
        private static List<string[]> Read(string name)
        {
            var rows = new List<string[]>();
            bool header = true;
            foreach (string line in File.ReadAllLines(Path.Combine(Dir(), name), Encoding.UTF8))
            {
                if (line.StartsWith("#", StringComparison.Ordinal) || line.Length == 0) continue;
                if (header) { header = false; continue; }
                rows.Add(line.Split('\t'));
            }
            return rows;
        }

        /// <summary>成功なら結果、HikariKitNayoseException なら "!INVALID"</summary>
        private static string Run(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitNayoseException)
            {
                return "!INVALID";
            }
        }

        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got) ng.Add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
        }

        private static void Done(List<string> ng, int count)
        {
            Assert.True(count > 0);
            Assert.True(ng.Count == 0, ng.Count + " 件の不一致\n" + string.Join("\n", ng.GetRange(0, Math.Min(ng.Count, 20))));
        }

        [Fact]
        public void 定数()
        {
            Assert.Equal(63, Nayose.Standard);
            Assert.Equal(255, Nayose.Loose);
            Assert.Equal(Nayose.Standard, Nayose.Width | Nayose.Compat | Nayose.Kanji | Nayose.Space | Nayose.Case | Nayose.Hyphen);
            Assert.Equal(Nayose.Loose, Nayose.Standard | Nayose.Symbol | Nayose.KanaLoose);
        }

        [Fact]
        public void テキストのそろえ()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string file in new[] { "nayose_text.tsv", "nayose_text_table.tsv" })
            {
                foreach (string[] r in Read(file))
                {
                    n++;
                    Check(ng, r[2], Run(() => Nayose.NormalizeText(r[0], int.Parse(r[1]))), file + " [" + r[0] + "] flags=" + r[1]);
                }
            }
            Done(ng, n);
        }

        [Fact]
        public void 標準の漢字()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_kanji.tsv"))
            {
                n++;
                Check(ng, r[1], Nayose.StandardKanji(r[0]), "kanji [" + r[0] + "]");
            }
            Done(ng, n);
        }

        [Fact]
        public void 会社名()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_company.tsv"))
            {
                n++;
                Check(ng, r[3], Run(() => Nayose.NormalizeCompany(r[0], int.Parse(r[1]), int.Parse(r[2]))),
                    "company [" + r[0] + "] flags=" + r[1] + " mode=" + r[2]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 法人格の分解()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_company_parts.tsv"))
            {
                n++;
                CompanyParts p = Nayose.CompanyParts(r[0]);
                Check(ng, r[1] + "\t" + r[2] + "\t" + r[3], p.Type + "\t" + p.Position + "\t" + p.Body, "parts [" + r[0] + "]");
            }
            Done(ng, n);
        }

        [Fact]
        public void 氏名()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_person.tsv"))
            {
                n++;
                Check(ng, r[2], Run(() => Nayose.NormalizePerson(r[0], int.Parse(r[1]))), "person [" + r[0] + "] flags=" + r[1]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 読みのカナ()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_kana.tsv"))
            {
                n++;
                Check(ng, r[2], Run(() => Nayose.NormalizeKana(r[0], int.Parse(r[1]))), "kana [" + r[0] + "] flags=" + r[1]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 住所()
        {
            var ng = new List<string>();
            int n = 0;
            foreach (string[] r in Read("nayose_address.tsv"))
            {
                n++;
                Check(ng, r[2], Run(() => Nayose.NormalizeAddress(r[0], int.Parse(r[1]))), "address [" + r[0] + "] flags=" + r[1]);
            }
            Done(ng, n);
        }

        [Fact]
        public void 範囲外はエラー()
        {
            Assert.Throws<HikariKitNayoseException>(() => Nayose.NormalizeText("a", -1));
            Assert.Throws<HikariKitNayoseException>(() => Nayose.NormalizeText("a", 256));
            Assert.Throws<HikariKitNayoseException>(() => Nayose.NormalizeCompany("a", 0, 3));
            Assert.Throws<HikariKitNayoseException>(() => Nayose.NormalizeCompany("a", 0, -1));
            Assert.Equal("", Nayose.NormalizeText("", 255));
        }

        [Fact]
        public void タブと改行も空白として取り除く()
        {
            Assert.Equal("山田太郎花子", Nayose.NormalizeText("山田\t太郎\n花子", Nayose.Space));
            Assert.Equal("山田 太郎", Nayose.NormalizePerson("\t山田 太郎\r\n", 0));
        }

        [Fact]
        public void 非BMPの字はサロゲートペアのまま1文字として扱う()
        {
            string yoshi = "\U00020BB7"; // 𠮷
            Assert.Equal(2, yoshi.Length);
            Assert.Equal(yoshi + "田", Nayose.NormalizeText(yoshi + " 田", Nayose.Space));
            Assert.Equal("吉", Nayose.StandardKanji(yoshi)); // 表で 𠮷 → 吉
            Assert.Equal("\U00029E3D", Nayose.StandardKanji("\U00029E3D")); // 表に無い非 BMP の字はそのまま
            Assert.Equal(yoshi + "田", Nayose.NormalizePerson("  " + yoshi + "田  ", 0));
            CompanyParts p = Nayose.CompanyParts("株式会社" + yoshi + "田");
            Assert.Equal(CompanyParts.PositionFront, p.Position);
            Assert.Equal("吉田", p.Body); // 本体には Kanji がかかる
            Assert.Equal(yoshi + "1-2-3", Nayose.NormalizeAddress(yoshi + "一丁目二番三号", 0));
            // 対になっていないサロゲートは壊さずに通す
            Assert.Equal("\ud842a", Nayose.NormalizeText("\ud842a", 0));
        }
    }
}
