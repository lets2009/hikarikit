using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Stats;
using Xunit;

namespace MileageTechno.HikariKit.Stats.Tests
{
    public class StatsTests
    {
        private static readonly string[] Tables = { "stats_basic.tsv", "stats_dispersion.tsv", "stats_quantile.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            StatsFuncs.Register(funcs);
            Assert.Equal(17, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 100, "照合した行数: " + n);
        }

        [Fact]
        public void 平均と標準偏差()
        {
            var v = new[] { "2", "4", "4", "4", "5", "5", "7", "9" };
            Assert.Equal("5.00", StatsCalc.Mean(v, 2, 1));
            Assert.Equal("2.00", StatsCalc.Stddev(v, 0, 2, 1));
        }

        [Fact]
        public void 途中が64ビットを超えても答えが入れば返す()
        {
            const string m = "999999999999999";
            var l = new List<string>();
            for (int i = 0; i < 9300; i++) l.Add(m);
            for (int i = 0; i < 9300; i++) l.Add("-" + m);
            l.Add("7");
            Assert.Equal("7", StatsCalc.Sum(l));
            Assert.Equal("250000000000.00", StatsCalc.Variance(new[] { "0", "999999.999999999" }, 0, 2, 1));
            var big = new List<string>();
            for (int i = 0; i < 9300; i++) big.Add(m);
            var e = Assert.Throws<HikariKitException>(() => StatsCalc.Sum(big));
            Assert.Equal("!RANGE", e.Code);
        }

        [Fact]
        public void 値なしは_null()
        {
            Assert.Null(StatsCalc.Min(new string[0]));
            Assert.Null(StatsCalc.Mean(new string[0], 2, 1));
            Assert.Null(StatsCalc.Mode(new[] { "1", "2", "3" }, 0));
        }
    }
}
