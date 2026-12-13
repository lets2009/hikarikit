using Xunit;

namespace MileageTechno.HikariKit.DatesCalc.Tests
{
    /// <summary>分岐の網羅（共通の部品の両側）</summary>
    public class BranchTests
    {
        [Fact]
        public void 日付の文字列の検査()
        {
            Assert.False(DateCalc.IsValidDate(null));
            Assert.False(DateCalc.IsValidDate("2026-02-30"));
            Assert.True(DateCalc.IsValidDate("2026-12-12"));
        }

        [Fact]
        public void 数字だけの検査と値()
        {
            Assert.False(DateCore.IsDig(""));
            Assert.False(DateCore.IsDig("12a"));
            Assert.True(DateCore.IsDig("0123"));
            Assert.Equal(123L, DateCore.DigVal("0123"));
            Assert.Equal(1000000000000000L, DateCore.DigVal("99999999999999999999"));
        }
    }
}
