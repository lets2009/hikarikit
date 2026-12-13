using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;
using Xunit;

namespace MileageTechno.HikariKit.Dates.Tests
{
    public class WarekiTests
    {
        [Fact]
        public void 書式()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("wareki.csv"))
            {
                DateTime d = Vectors.D(r[0]);
                for (int st = 0; st < 4; st++)
                {
                    string got;
                    try { got = Wareki.Format(d, (WarekiStyle)st); }
                    catch (HikariKitDateException e) { got = Vectors.KindName(e); }
                    if (got != r[1 + st]) ng.Add(r[0] + " style=" + st + " 期待=" + r[1 + st] + " 結果=" + got);
                }
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 読み取り()
        {
            var ng = new List<string>();
            foreach (var r in Vectors.Read("wareki_parse.csv"))
            {
                string got;
                try { got = Vectors.Iso(Wareki.Parse(r[0])); }
                catch (HikariKitDateException e) { got = Vectors.KindName(e); }
                if (got != r[1]) ng.Add("[" + r[0] + "] 期待=" + r[1] + " 結果=" + got);

                DateTime dt;
                bool ok = Wareki.TryParse(r[0], out dt);
                if (ok != (r[1].Length == 10)) ng.Add("TryParse [" + r[0] + "]");
            }
            Assert.True(ng.Count == 0, string.Join("\n", ng));
        }

        [Fact]
        public void 元号と年()
        {
            Assert.Equal(Era.Reiwa, Wareki.EraOf(new DateTime(2019, 5, 1)));
            Assert.Equal(1, Wareki.EraYear(new DateTime(2019, 5, 1)));
            Assert.Equal(new DateTime(1989, 1, 7), Wareki.ToDate(Era.Showa, 64, 1, 7));
            Assert.Equal(HikariKitDateErrorKind.Invalid,
                Assert.Throws<HikariKitDateException>(() => Wareki.ToDate(Era.Showa, 64, 1, 8)).Kind);
            Assert.Equal(HikariKitDateErrorKind.Parse, Assert.Throws<HikariKitDateException>(() => Wareki.Parse(null)).Kind);
            Assert.Equal(HikariKitDateErrorKind.Invalid,
                Assert.Throws<HikariKitDateException>(() => Wareki.Format(new DateTime(2019, 5, 1), (WarekiStyle)9)).Kind);
            Assert.Equal("令和8年12月8日", Wareki.Format(new DateTime(2026, 12, 8, 15, 30, 0)));
            Assert.Equal("昭和", Era.Showa.Kanji());
            Assert.Equal('H', Era.Heisei.Letter());
        }
    }
}
