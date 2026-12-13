using System;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.DatesText.Tests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class BranchTests
    {
        [Fact]
        public void 書式の記号を全部使う()
        {
            Assert.Equal("2026 26 12 12 12 12 Saturday Sat 土曜日 土 令和 令 R 8 08 8",
                DateText.FormatDate(new DateTime(2026, 12, 12), "yyyy yy m mm d dd dddd ddd aaaa aaa ggg gg g e ee E"));
            Assert.Equal("元", DateText.FormatDate(new DateTime(2019, 5, 1), "E"));
        }

        [Fact]
        public void 桁が大きすぎる数は誤り()
        {
            Assert.ThrowsAny<HikariKitDateException>(() => DateText.ParseDate("99999999999999999999年1月1日"));
            Assert.ThrowsAny<HikariKitDateException>(() => DateText.ParseDate("令和99999999999999999999年1月1日"));
            Assert.ThrowsAny<HikariKitDateException>(() => DateText.ParseDate("九九九九九九九九九九九九九九九九九九九九九年一月一日"));
            Assert.ThrowsAny<HikariKitDateException>(() => DateText.ParseDate("令和九九九九九九九九九九九九九九九九九九九九九年一月一日"));
        }

        [Fact]
        public void 漢数字の位取りの千と百と十()
        {
            Assert.Equal(new DateTime(2321, 1, 1), DateText.ParseDate("二千三百二十一年一月一日"));
            Assert.Equal(new DateTime(2000, 1, 1), DateText.ParseDate("二千年一月一日"));
            Assert.Equal(new DateTime(1100, 1, 1), DateText.ParseDate("千百年一月一日"));
            Assert.Equal(new DateTime(1110, 1, 1), DateText.ParseDate("千百十年一月一日"));
        }
    }
}
