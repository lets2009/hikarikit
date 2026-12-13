using MileageTechno.HikariKit.Numtext;
using Xunit;

namespace HikariKitTests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class NumtextBranchTests
    {
        [Fact]
        public void 三桁区切りの固定小数は正も負も()
        {
            Assert.Equal("1,234.50", Format.Fixed(123450, 2, true));
            Assert.Equal("-1,234.50", Format.Fixed(-123450, 2, true));
            Assert.Equal("12.50", Format.Fixed(1250, 2, true));
        }
    }
}
