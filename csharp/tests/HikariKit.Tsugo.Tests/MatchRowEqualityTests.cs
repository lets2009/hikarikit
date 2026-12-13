using Xunit;

namespace MileageTechno.HikariKit.Tsugo.Tests
{
    /// <summary>突合の結果の行（MatchRow）の等価・ハッシュ・文字列表現</summary>
    public class MatchRowEqualityTests
    {
        [Fact]
        public void 等価とハッシュと文字列()
        {
            var a = new MatchRow("DIFF", 1, 2, "1");
            var b = new MatchRow("DIFF", 1, 2, "1");
            Assert.True(a.Equals((object)b));
            Assert.False(a.Equals((object)"x"));
            Assert.False(a.Equals(null));
            Assert.False(a.Equals(new MatchRow("DIFF", 1, 2, "2")));
            Assert.Equal(a.GetHashCode(), b.GetHashCode());
            Assert.Equal("MatchRow(DIFF, 1, 2, 1)", a.ToString());
            Assert.Equal(new MatchRow(null, 0, 0, null).GetHashCode(), new MatchRow(null, 0, 0, null).GetHashCode());
        }
    }
}
