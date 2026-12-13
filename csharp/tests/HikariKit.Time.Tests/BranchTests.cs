using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Time;
using Xunit;

namespace HikariKitTests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class TimeBranchTests
    {
        [Fact]
        public void 時間の書き方が大きすぎると範囲の外()
        {
            HikariKitException e = Assert.Throws<HikariKitException>(() => Duration.Parse("6000000分"));
            Assert.Equal(HikariKitErrorKind.Range, e.Kind);
            Assert.Equal(5999999, Duration.Parse("5999999分"));
        }
    }
}
