using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    public class BusinessCalendarTests
    {
        private static void Check(List<string> ng, string expect, string got, string label)
        {
            if (expect != got) ng.Add(label + " 期待=" + expect + " 結果=" + got);
        }

        /// <summary>答え。日付のエラーは種類の名前（RANGE・INVALID）にする（正解表に境目のエラーの行がある）</summary>
        private static string Ev(Func<string> f)
        {
            try
            {
                return f();
            }
            catch (HikariKitDateException e)
            {
                return Vectors.KindName(e);
            }
        }

        [Fact]
        public void 営業日の判定()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("bd_is.csv"))
            {
                string got = Ev(() => Vectors.Calendar(r[1], r[2]).IsBusinessDay(Vectors.D(r[0])) ? "1" : "0");
                Check(ng, r[3], got, "is " + r[0] + " flags=" + r[1]);
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void n営業日後()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("bd_add.csv"))
            {
                string got = Ev(() => Vectors.Iso(Vectors.Calendar(r[2], r[3]).AddBusinessDays(Vectors.D(r[0]), Vectors.I(r[1]))));
                Check(ng, r[4], got, "add " + r[0] + " n=" + r[1] + " flags=" + r[2]);
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 寄せ()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("bd_adjust.csv"))
            {
                string got = Ev(() => Vectors.Iso(Vectors.Calendar(r[2], r[3]).AdjustDate(Vectors.D(r[0]), (Adjust)Vectors.I(r[1]))));
                Check(ng, r[4], got, "adjust " + r[0] + " mode=" + r[1]);
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 営業日数()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("bd_count.csv"))
            {
                string got = Ev(() => Vectors.Calendar(r[2], r[3]).CountBusinessDays(Vectors.D(r[0]), Vectors.D(r[1])).ToString(System.Globalization.CultureInfo.InvariantCulture));
                Check(ng, r[4], got, "count " + r[0] + "〜" + r[1]);
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 締め日と支払日()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("payment.csv"))
            {
                string got = Ev(() => Vectors.Iso(Vectors.Calendar(r[5], r[6]).PaymentDate(Vectors.D(r[0]),
                    Vectors.I(r[1]), Vectors.I(r[2]), Vectors.I(r[3]), (Adjust)Vectors.I(r[4]))));
                Check(ng, r[7], got, "payment " + string.Join(",", r));
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 月のn番目の営業日()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("bd_nth.csv"))
            {
                string got;
                try
                {
                    got = Vectors.Iso(Vectors.Calendar(r[3], r[4]).NthBusinessDayOfMonth(Vectors.I(r[0]), Vectors.I(r[1]), Vectors.I(r[2])));
                }
                catch (HikariKitDateException e)
                {
                    got = Vectors.KindName(e);
                }
                Check(ng, r[5], got, "nth " + r[0] + "-" + r[1] + " n=" + r[2] + " flags=" + r[3]);
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
            Assert.Equal(new DateTime(2026, 12, 28), BusinessCalendar.Government.LastBusinessDayOfMonth(2026, 12));
            Assert.Equal(new DateTime(2027, 1, 4), BusinessCalendar.Government.FirstBusinessDayOfMonth(2027, 1));
        }

        [Fact]
        public void エラー()
        {
            Assert.Equal(HikariKitDateErrorKind.Range, Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Standard.IsBusinessDay(new DateTime(2100, 1, 4))).Kind);
            Assert.True(BusinessCalendar.Of(OffDays.None).IsBusinessDay(new DateTime(2100, 1, 4)));
            Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Standard.AddBusinessDays(new DateTime(2099, 12, 30), 5));
            Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Standard.AdjustDate(new DateTime(2026, 12, 12), (Adjust)9));
            Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Standard.PaymentDate(new DateTime(2026, 1, 1), -1, 1, 0, Adjust.None));
            Assert.Equal(HikariKitDateErrorKind.Range, Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Of(OffDays.None).AddBusinessDays(DateTime.MaxValue.Date, 1)).Kind);

            // 毎日休み → 無限ループせず Invalid
            var all = new List<DateTime>();
            for (var d = new DateTime(2026, 1, 1); d <= new DateTime(2027, 1, 1); d = d.AddDays(1)) all.Add(d);
            Assert.Equal(HikariKitDateErrorKind.Invalid, Assert.Throws<HikariKitDateException>(
                () => BusinessCalendar.Of(OffDays.None).WithClosedDays(all).AddBusinessDays(new DateTime(2025, 12, 31), 1)).Kind);
        }

        [Fact]
        public void 時刻つきの日付も日付として扱う()
        {
            var cal = BusinessCalendar.Standard.WithClosedDays(new[] { new DateTime(2026, 8, 13, 9, 0, 0) });
            Assert.False(cal.IsBusinessDay(new DateTime(2026, 8, 13, 18, 0, 0)));
            Assert.Equal(new DateTime(2026, 12, 14), cal.AddBusinessDays(new DateTime(2026, 12, 11, 17, 0, 0), 1));
        }
    }
}
