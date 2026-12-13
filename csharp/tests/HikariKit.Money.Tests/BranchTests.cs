using Xunit;

namespace MileageTechno.HikariKit.Money.Tests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class BranchTests
    {
        [Fact]
        public void 三桁区切りは正も負も()
        {
            Assert.Equal("-1,234,567", KanjiNumbers.WithCommas(-1234567));
            Assert.Equal("1,234,567", KanjiNumbers.WithCommas(1234567));
            Assert.Equal("123", KanjiNumbers.WithCommas(123));
        }
    }
}
