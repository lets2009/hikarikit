using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Time;
using Xunit;

namespace HikariKitTests
{
    public class TimeTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            TimeFuncs.Register(t);
            Assert.Equal(16, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "time_clock.tsv", "time_duration.tsv", "time_datetime.tsv" }) > 100);
        }

        [Fact]
        public void 時刻と時間()
        {
            Assert.Equal("15:30", Clock.Parse("午後3時30分"));
            Assert.Equal("7.75", Duration.ToDecimal(465, 2, 1));
            Assert.Equal("2026-01-01 00:00", ClockDateTime.AddMinutes("2025-12-31 23:59", 1));
            Assert.Equal(HikariKitErrorKind.Range, Assert.Throws<HikariKitException>(() => Clock.Parse("48:00")).Kind);
        }
    }
}
