using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Aggregate;
using Xunit;

namespace MileageTechno.HikariKit.Aggregate.Tests
{
    public class AggregateTests
    {
        private static readonly string[] Tables = { "aggregate_age.tsv", "aggregate_cross.tsv", "aggregate_histogram.tsv", "aggregate_period.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            AggregateFuncs.Register(funcs);
            Assert.Equal(9, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 9 * 3, "照合した行数: " + n);
        }
    }
}
