using MileageTechno.HikariKit.Bizcore;
using Xunit;

namespace MileageTechno.HikariKit.Report.Tests
{
    /// <summary>列が 1 つも無い表</summary>
    public class CoverageExtraTests
    {
        [Fact]
        public void 列の無い行だけの表は誤り()
        {
            Assert.Throws<HikariKitException>(() => Format.BlankRepeats(new[] { new string[0] }, ""));
        }

        [Fact]
        public void 幅ちょうどなら余白は付かない()
        {
            Assert.Equal("123", Format.Amount("123", 3, 0, false, false));
            Assert.Equal("  123", Format.Amount("123", 5, 0, false, false));
        }
    }
}
