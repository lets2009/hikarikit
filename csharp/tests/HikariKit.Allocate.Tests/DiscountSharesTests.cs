using MileageTechno.HikariKit.Allocate;
using MileageTechno.HikariKit.Bizcore;
using Xunit;

namespace HikariKitTests
{
    /// <summary>明細ごとの値引き額（tsuhan が使う内部 API）の誤り</summary>
    public class DiscountSharesTests
    {
        [Fact]
        public void 値引きが合計を超えると誤り()
        {
            Assert.Throws<HikariKitException>(() => Split.DiscountShares(new long[] { 100, 200 }, 301, 0));
            Assert.Throws<HikariKitException>(() => Split.DiscountShares(new long[] { 100, 200 }, -1, 0));
            Assert.Throws<HikariKitException>(() => Split.DiscountShares(new long[0], 0, 0));
            Assert.Equal(300L, Sum(Split.DiscountShares(new long[] { 100, 200 }, 300, 0)));
        }

        private static long Sum(System.Collections.Generic.IList<long> xs)
        {
            long s = 0;
            foreach (long x in xs) s += x;
            return s;
        }
    }
}
