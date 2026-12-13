using System;
using System.Collections.Generic;
using Xunit;

namespace MileageTechno.HikariKit.Tsugo.Tests
{
    /// <summary>null を渡したときの誤り</summary>
    public class NullArgTests
    {
        [Fact]
        public void 引数がnullなら誤り()
        {
            Assert.Throws<ArgumentNullException>(() => Combination.Find(null, 1, ""));
            Assert.Throws<ArgumentNullException>(() => Combination.Find(new List<long>(), 1, null));
            var rows = new List<IReadOnlyList<string>>();
            Assert.Throws<ArgumentNullException>(() => Match.Reconcile(null, rows, "x"));
            Assert.Throws<ArgumentNullException>(() => Match.Reconcile(rows, null, "x"));
            Assert.Throws<ArgumentNullException>(() => Match.Reconcile(rows, rows, null));
            Assert.Throws<ArgumentNullException>(() => Match.Summary(null));
        }

        private static IReadOnlyList<IReadOnlyList<string>> T(params string[][] rows)
        {
            var l = new List<IReadOnlyList<string>>();
            foreach (string[] r in rows) l.Add(r);
            return l;
        }

        [Fact]
        public void 桁が多すぎるnormは誤り()
        {
            Assert.Throws<HikariKitTsugoException>(() => Match.Reconcile(T(), T(), "key=1:1;norm=1000"));
            Assert.Throws<HikariKitTsugoException>(() => Match.Reconcile(T(), T(), "key=1:1;norm=256"));
        }

        [Fact]
        public void 日付の桁が数字でなければ読めない列と短い行とnullの列()
        {
            // 日付が読めない（'0' より小さい文字・'9' より大きい文字）→ BAD
            IReadOnlyList<MatchRow> r = Match.Reconcile(
                T(new[] { "A", "2026-11-3 " }, new[] { "B", "2026-11-3a" }, new[] { "C" }, new[] { "D", null }),
                T(new[] { "A", "2026-11-30" }, new[] { "B", "2026-11-30" }, new[] { "C", "2026-11-30" }, new[] { "D", "2026-11-30" }),
                "key=1:1;cmp=2:2:date:0");
            Assert.Equal(4, r.Count);
            Assert.All(r, x => Assert.Equal("BAD", x.Status));
        }
    }
}
