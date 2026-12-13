using System.Collections.Generic;
using Xunit;

namespace MileageTechno.HikariKit.Doitsu.Tests
{
    /// <summary>結果の行（GroupRow・PairRow・PairScore）の等価・ハッシュ・文字列表現</summary>
    public class RowEqualityTests
    {
        [Fact]
        public void 束ねの行の等価とハッシュと文字列()
        {
            var a = new GroupRow(1, 1, 1, 100, 2, 90);
            var b = new GroupRow(1, 1, 1, 100, 2, 90);
            Assert.True(a.Equals((object)b));
            Assert.False(a.Equals((object)"x"));
            Assert.False(a.Equals(null));
            Assert.False(a.Equals(new GroupRow(1, 1, 1, 100, 2, 91)));
            Assert.Equal(a.GetHashCode(), b.GetHashCode());
            Assert.Equal("GroupRow(1, 1, 1, 100, 2, 90)", a.ToString());
        }

        [Fact]
        public void 組の行の等価とハッシュと文字列()
        {
            var a = new PairRow(1, 2, 100, "1:100");
            var b = new PairRow(1, 2, 100, "1:100");
            Assert.True(a.Equals((object)b));
            Assert.False(a.Equals((object)"x"));
            Assert.False(a.Equals(null));
            Assert.False(a.Equals(new PairRow(1, 2, 99, "1:100")));
            Assert.Equal(a.GetHashCode(), b.GetHashCode());
            Assert.Equal("PairRow(1, 2, 100, 1:100)", a.ToString());
        }

        [Fact]
        public void 電話番号の先頭の空白と国番号は読み飛ばす()
        {
            PairScore s = Score.Pair(new[] { " +81 3-1234-5678" }, new[] { "03-1234-5678" }, "fields=1:phone:100");
            Assert.Equal(100, s.Total);
            Assert.Equal("100|1:100", s.ToString());
        }

        [Fact]
        public void 点数の等価とハッシュ()
        {
            string[] x = { "サンプル商事株式会社", "03-0000-1234" };
            string[] y = { "株式会社サンプル商事", "0300001234" };
            const string spec = "fields=1:company:60,2:phone:40";
            PairScore a = Score.Pair(x, y, spec);
            PairScore b = Score.Pair(x, y, spec);
            Assert.True(a.Equals(b));
            Assert.True(a.Equals((object)b));
            Assert.False(a.Equals((object)"x"));
            Assert.False(a.Equals(null));
            Assert.Equal(a.GetHashCode(), b.GetHashCode());
            PairScore c = Score.Pair(new[] { "x", "03" }, new[] { "", "03" }, spec);   // 比べなかった項目あり（null の点）
            Assert.False(a.Equals(c));
            Assert.Equal(c.GetHashCode(), Score.Pair(new[] { "x", "03" }, new[] { "", "03" }, spec).GetHashCode());
        }
    }
}
