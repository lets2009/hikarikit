using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Numtext;
using Xunit;

namespace HikariKitTests
{
    public class NumtextTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            NumtextFuncs.Register(t);
            Assert.Equal(10, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "numtext_parse.tsv", "numtext_kanji.tsv", "numtext_format.tsv" }) > 100);
        }

        [Fact]
        public void 読み書きの例()
        {
            Assert.Equal(123457, Parse.Fixed("¥1,234.567", 2, 1));
            Assert.Equal(15000, Parse.Amount("1.5万", 1));
            Assert.Equal(12000, Kanji.Parse("壱万弐千"));
            Assert.Equal("二〇二六", Kanji.ToPositional(2026));
            Assert.Equal("-1,234.50", Format.Fixed(-123450, 2, true));
            Assert.Equal("3億5,000万円", Format.ManOku(350000000, 1));
            Assert.Equal(HikariKitErrorKind.Parse, Assert.Throws<HikariKitException>(() => Parse.Amount("abc", 1)).Kind);
        }
    }
}
