using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.DatesCalendar.Tests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class BranchTests
    {
        [Fact]
        public void 日付の範囲の終わりが日付でなければ誤り()
        {
            var e = Assert.Throws<HikariKitCalendarException>(() => CompanyCalendar.Normalize("base=std;dates=2026-01-01..2026-13-01"));
            Assert.Equal("dates:1", e.Where);
            Assert.Equal("base=std;dates=2026-01-01..2026-01-03", CompanyCalendar.Normalize("base=std;dates=2026-01-01..2026-01-03"));
        }
    }
}
