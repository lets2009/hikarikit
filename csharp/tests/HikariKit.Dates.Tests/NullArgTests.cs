using System;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    /// <summary>null を渡したときの誤り</summary>
    public class NullArgTests
    {
        [Fact]
        public void 休みの日の一覧がnullなら誤り()
        {
            Assert.Throws<ArgumentNullException>(() => BusinessCalendar.Standard.WithClosedDays(null));
        }
    }
}
