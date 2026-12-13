using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using Xunit;

namespace MileageTechno.HikariKit.Text.Tests
{
    /// <summary>全言語共通の正解表（tests/vectors/text_*.tsv）で照合する</summary>
    public class TextVectorsTests
    {
        private static string Dir()
        {
            string env = Environment.GetEnvironmentVariable("HIKARIKIT_VECTORS");
            if (!string.IsNullOrEmpty(env)) return env;
            var dir = new DirectoryInfo(AppContext.BaseDirectory);
            while (dir != null)
            {
                string p = Path.Combine(dir.FullName, "tests", "vectors");
                if (File.Exists(Path.Combine(p, "text_kana.tsv"))) return p;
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

        /// <summary>成功なら結果、HikariKitTextException なら "!INVALID@位置"</summary>
        private static string Run(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitTextException e)
            {
                return "!INVALID@" + e.Index.ToString(CultureInfo.InvariantCulture);
            }
        }

        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got)
            {
                ng.Add(label + "\n  期待=[" + expect + "]\n  結果=[" + got + "]");
            }
        }

        private static void AssertNone(List<string> ng, int rows)
        {
            Assert.True(rows > 0, "正解表が空です");
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        private static string Hex(byte[] b)
        {
            return string.Concat(b.Select(x => x.ToString("X2", CultureInfo.InvariantCulture)));
        }

        private static KanaFlags F(string s)
        {
            return (KanaFlags)int.Parse(s, CultureInfo.InvariantCulture);
        }

        [Fact]
        public void 全角から半角()
        {
            var ng = new List<string>();
            var rows = Read("text_hankaku.tsv");
            foreach (var r in rows)
                Check(ng, r[2], Kana.ToHankaku(r[0], F(r[1])), "hankaku [" + r[0] + "] flags=" + r[1]);
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void 半角から全角()
        {
            var ng = new List<string>();
            var rows = Read("text_zenkaku.tsv");
            foreach (var r in rows)
                Check(ng, r[2], Kana.ToZenkaku(r[0], F(r[1])), "zenkaku [" + r[0] + "] flags=" + r[1]);
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void ひらがなとカタカナ()
        {
            var ng = new List<string>();
            var rows = Read("text_kana.tsv");
            foreach (var r in rows)
            {
                Check(ng, r[1], Kana.HiraganaToKatakana(r[0]), "hira→kata [" + r[0] + "]");
                Check(ng, r[2], Kana.KatakanaToHiragana(r[0]), "kata→hira [" + r[0] + "]");
            }
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void 全銀カナ()
        {
            var ng = new List<string>();
            var rows = Read("text_zengin.tsv");
            foreach (var r in rows)
            {
                bool ext = r[1] == "1";
                Check(ng, r[2], Run(() => Zengin.ToZengin(r[0], ext)), "zengin [" + r[0] + "] ext=" + r[1]);
                Check(ng, r[3], Run(() => Hex(Zengin.ToZenginBytes(r[0], ext))), "zenginBytes [" + r[0] + "]");
            }
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void 口座名義の略語()
        {
            var ng = new List<string>();
            var rows = Read("text_zengin_name.tsv");
            foreach (var r in rows)
                Check(ng, r[2], Run(() => Zengin.AccountName(r[0], r[1] == "1")), "accountName [" + r[0] + "] ext=" + r[1]);
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void CP932()
        {
            var ng = new List<string>();
            var rows = Read("text_cp932.tsv");
            foreach (var r in rows)
            {
                Check(ng, r[1], Cp932.FindNonCp932(r[0]).ToString(CultureInfo.InvariantCulture), "find [" + r[0] + "]");
                Check(ng, r[2], Cp932.ToCp932Safe(r[0]), "safe [" + r[0] + "]");
                Check(ng, r[3], Cp932.FindNonCp932(Cp932.ToCp932Safe(r[0])).ToString(CultureInfo.InvariantCulture), "safe→find [" + r[0] + "]");
                Check(ng, (r[1] == "-1").ToString(), Cp932.IsCp932(r[0]).ToString(), "is [" + r[0] + "]");
            }
            AssertNone(ng, rows.Count);
        }

        [Fact]
        public void CP932の表は_NETのCP932と一致する()
        {
            // .NET の CP932（コードページ 932）で「変換して読み戻して同じ」になる BMP の文字と、表が一致するか。
            // 差が出るのは .NET だけが 1 バイトをそのまま通す 5 文字（U+0080 と U+F8F0〜U+F8F3）のみ。
            // Java の MS932 とは差が無く、表は変えない。差が増減したらこのテストが落ちる。
            const string 既知の差 = "U+0080 U+F8F0 U+F8F1 U+F8F2 U+F8F3";
            Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);
            Encoding enc = Encoding.GetEncoding(932, EncoderFallback.ExceptionFallback, DecoderFallback.ExceptionFallback);
            var ng = new List<string>();
            for (int c = 0; c <= 0xFFFF; c++)
            {
                if (c >= 0xD800 && c <= 0xDFFF)
                {
                    Assert.False(Cp932.IsCp932Char(c));
                    continue;
                }
                string s = ((char)c).ToString();
                bool roundTrip;
                try
                {
                    roundTrip = enc.GetString(enc.GetBytes(s)) == s;
                }
                catch (EncoderFallbackException)
                {
                    roundTrip = false;
                }
                catch (DecoderFallbackException)
                {
                    roundTrip = false;
                }
                if (roundTrip != Cp932.IsCp932Char(c))
                {
                    ng.Add(string.Format(CultureInfo.InvariantCulture, "U+{0:X4}", c));
                }
            }
            Assert.Equal(既知の差, string.Join(" ", ng));
        }

        [Fact]
        public void その他()
        {
            // タブは TSV に書けないのでここで
            Assert.Equal(5, Assert.Throws<HikariKitTextException>(() => Zengin.ToZengin("ﾔﾏﾀﾞ \tﾀﾛｳ", false)).Index);
            // サロゲートペアを壊さない・位置はコードポイントで数える
            Assert.Equal("𠮷ABC", Kana.ToHankaku("𠮷ＡＢＣ", KanaFlags.All));
            Assert.Equal(2, Assert.Throws<HikariKitTextException>(() => Zengin.ToZengin("ヤマ𠮷", false)).Index);
            Assert.Equal(2, Cp932.FindNonCp932("あい𠮷う"));
            // 略語表
            Assert.Equal("ｶ", Zengin.FindAbbreviation("株式会社").Kana);
            Assert.Equal(Zengin.Category.Business, Zengin.FindAbbreviation("生命保険").Category);
            Assert.Null(Zengin.FindAbbreviation("株式"));
            Assert.Equal(64, Zengin.Abbreviations.Count);
            // 全銀の結果は必ず 1 バイト文字（\ は円記号の位置 0x5C）
            byte[] b = Zengin.ToZenginBytes("ヤマダ￥タロウ", true);
            Assert.Equal(8, b.Length);
            Assert.Equal(0x5C, b[4]);
            Assert.NotNull(Kana.ToZenkaku("", KanaFlags.All));
        }
    }
}
