using System;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    /// <summary>元号の列挙の範囲外の値は日付の誤り（Invalid）</summary>
    public class EraRangeTests
    {
        [Fact]
        public void 範囲外の元号は誤り()
        {
            var e = Assert.Throws<HikariKitDateException>(() => ((Era)9).Start());
            Assert.Equal(HikariKitDateErrorKind.Invalid, e.Kind);
            Assert.Throws<HikariKitDateException>(() => ((Era)0).Kanji());
            Assert.Throws<HikariKitDateException>(() => ((Era)6).Letter());
        }
    }
}
