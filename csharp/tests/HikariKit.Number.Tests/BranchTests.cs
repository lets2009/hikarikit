using Xunit;

namespace MileageTechno.HikariKit.Number.Tests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class BranchTests
    {
        [Fact]
        public void 学校番号の先頭が0や数字でないと不正()
        {
            Assert.False(PublicCodes.IsValidSchoolCode("A113101234560"));
            Assert.False(PublicCodes.IsValidSchoolCode("A1131ABCDEFG0"));
        }

        [Fact]
        public void 全角を半角にする範囲の外側の文字()
        {
            // 取り除く記号（スペース・ハイフン類）の前後の文字は残る
            Assert.Equal("\u0001z\u2011\u2016\u2213\u30FD\u3001\uFF0E\uFFFF", CheckDigits.Normalize("\u0001 z-\u2011\u2016\u2213\u30FD\u3001\uFF0E\uFFFF\u3000\u2010\u2015\u2212\u30FC\uFF0D"));
            Assert.Equal("／09：＠AZ［｀az｛あ", CheckDigits.Normalize("／０９：＠ＡＺ［｀ａｚ｛あ"));
        }
    }
}
