using System.Numerics;
using MileageTechno.HikariKit.Bizcore;
using Xunit;

namespace HikariKitTests
{
    /// <summary>共通の部品（Bizcore）の誤りの分岐と並べ替えの順</summary>
    public class BizcoreBranchTests
    {
        [Fact]
        public void コードポイントの順()
        {
            string astral = "\U0001F600";                    // サロゲートの組（U+1F600）
            Assert.True(CodePointOrder.Compare(astral, "Ａ") > 0);   // 補助面は U+FF21 より後
            Assert.True(CodePointOrder.Compare("Ａ", astral) < 0);
            Assert.True(CodePointOrder.Compare("a", "b") < 0);
            Assert.True(CodePointOrder.Compare("b", "a") > 0);
            Assert.Equal(0, CodePointOrder.Compare("ab", "ab"));
            Assert.True(CodePointOrder.Compare("a", "ab") < 0);
            Assert.True(CodePointOrder.Compare("ab", "a") > 0);
        }

        [Fact]
        public void 小数の読み取りの誤り()
        {
            Assert.Throws<HikariKitException>(() => Decimals.Parse(null, 2));
            Assert.Throws<HikariKitException>(() => Decimals.Parse("-1.5", 2));
            Assert.Equal(new BigInteger(-150), Decimals.Parse("-1.5", 2, true));
        }

        [Fact]
        public void 整数と端数処理の誤り()
        {
            Assert.Throws<HikariKitException>(() => Num.CheckRoundMode(4));
            Assert.Throws<HikariKitException>(() => Num.CheckRoundMode(5, true));
            Assert.Equal(4, Num.CheckRoundMode(4, true));
            Assert.Throws<HikariKitException>(() => Num.RoundDiv(1, 0, 0));
            Assert.Throws<HikariKitException>(() => Num.RoundDiv(1, 1, 5));
            Assert.Throws<HikariKitException>(() => Num.RoundDiv(1, 1, -1));
            Assert.Throws<HikariKitException>(() => Num.Isqrt(-1));
            Assert.Throws<HikariKitException>(() => Num.ParseAsciiInt(null));
            Assert.Throws<HikariKitException>(() => Num.ParseAsciiInt("5", null, 4));
            var e = Assert.Throws<HikariKitException>(() => Num.ParseAsciiInt("5", null, 4, null, true));
            Assert.Equal(HikariKitErrorKind.Range, e.Kind);
        }

        [Fact]
        public void べき乗の範囲()
        {
            Assert.Throws<HikariKitException>(() => Scaled.Pow10(-1));
            Assert.Throws<HikariKitException>(() => Scaled.Pow10(19));
            Assert.Equal(new BigInteger(100000), Scaled.Pow10(5));
        }

        [Fact]
        public void 正の値の読み取りと平方根()
        {
            Assert.Equal(new BigInteger(150), Decimals.Parse("1.5", 2));
            Assert.Equal(new BigInteger(150), Decimals.Parse("1.5", 2, true));
            Assert.Equal(new BigInteger(3), Num.Isqrt(10));
            Assert.Equal(BigInteger.Zero, Num.Isqrt(0));
        }
    }
}
