using Xunit;

namespace MileageTechno.HikariKit.Nayose.Tests
{
    /// <summary>住所の正規化の端（補助面の文字・号の扱い）</summary>
    public class AddressExtraTests
    {
        [Fact]
        public void 補助面の文字と号()
        {
            Assert.Equal("\U0001F600", Nayose.NormalizeAddress("\U0001F600", Nayose.Standard));
            Assert.Equal("12号館", Nayose.NormalizeAddress("12号館", Nayose.Standard));
            Assert.Equal("1-2-3館", Nayose.NormalizeAddress("1-2-3号館", Nayose.Standard));
        }

        [Fact]
        public void 番や丁目や番地のあとの漢数字()
        {
            int f = Nayose.Standard;
            foreach (string s in new[] { "番の二", "丁目の二", "番地の二", "地の二", "ABの二", "丁Xの二", "番Xの二", "の二", "X二", "二" })
            {
                Assert.NotNull(Nayose.NormalizeAddress(s, f));
            }
        }
    }
}
