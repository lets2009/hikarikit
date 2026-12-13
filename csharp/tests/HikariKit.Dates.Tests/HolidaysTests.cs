using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    public class HolidaysTests
    {
        [Fact]
        public void 内閣府の表と全日一致する()
        {
            var expect = new Dictionary<DateTime, string>();
            int maxYear = 0;
            foreach (var r in Vectors.Read("holidays.csv"))
            {
                DateTime d = Vectors.D(r[0]);
                expect[d] = r[1];
                maxYear = Math.Max(maxYear, d.Year);
            }
            var ng = new List<string>();
            int days = 0;
            for (var d = new DateTime(Holidays.MinYear, 1, 1); d.Year <= maxYear; d = d.AddDays(1))
            {
                string e;
                expect.TryGetValue(d, out e);
                string g = Holidays.NameOf(d);
                if (e != g) ng.Add(Vectors.Iso(d) + " 期待=" + e + " 結果=" + g);
                if (Holidays.IsHoliday(d) != (e != null)) ng.Add(Vectors.Iso(d) + " IsHoliday");
                days++;
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng.GetRange(0, Math.Min(20, ng.Count))));
            Assert.True(days > 26000);
        }

        [Fact]
        public void 範囲外はRange()
        {
            var e = Assert.Throws<HikariKitDateException>(() => Holidays.NameOf(new DateTime(1954, 12, 31)));
            Assert.Equal(HikariKitDateErrorKind.Range, e.Kind);
            Assert.Throws<HikariKitDateException>(() => Holidays.IsHoliday(new DateTime(2100, 1, 1)));
        }

        [Fact]
        public void 公表前の年は予測として妥当な数()
        {
            for (int y = 2028; y <= Holidays.MaxYear; y++)
            {
                int cnt = 0;
                for (var d = new DateTime(y, 1, 1); d.Year == y; d = d.AddDays(1))
                {
                    if (Holidays.IsHoliday(d)) cnt++;
                }
                Assert.InRange(cnt, 16, 22);
            }
            Assert.Equal("成人の日", Holidays.NameOf(new DateTime(2028, 1, 10)));
            Assert.Equal("休日", Holidays.NameOf(new DateTime(2032, 9, 21)));
        }

        [Fact]
        public void 時刻は無視する()
        {
            Assert.Equal("勤労感謝の日", Holidays.NameOf(new DateTime(2026, 11, 23, 23, 59, 59)));
        }
    }
}
