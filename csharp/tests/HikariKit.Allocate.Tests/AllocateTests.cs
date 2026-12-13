using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Allocate;
using MileageTechno.HikariKit.Bizcore;
using Xunit;

namespace HikariKitTests
{
    public class AllocateTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            AllocateFuncs.Register(t);
            Assert.Equal(13, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "allocate_split.tsv", "allocate_price.tsv", "allocate_average.tsv" }) > 100);
        }

        [Fact]
        public void 按分の例()
        {
            Assert.Equal(new long[] { 34, 33, 33 }, Split.Equal(100, 3, 0).ToArray());
            Assert.Equal(new long[] { 3333, 3333, 3334 }, Split.ByRatio(10000, new long[] { 1, 1, 1 }, 2).ToArray());
            Assert.Equal(new long[] { 2, 3, 5 }, Split.DiscountShares(new long[] { 100, 200, 300 }, 10, 0).ToArray());
            Assert.Equal("12.50", Average.Weighted(new[] { "10", "15" }, new[] { "1", "1" }, 2, 1));
            Assert.Equal(HikariKitErrorKind.Invalid, Assert.Throws<HikariKitException>(() => Split.ByRatio(10, new long[0], 0)).Kind);
        }
    }
}
