using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Ranking;
using Xunit;

namespace MileageTechno.HikariKit.Ranking.Tests
{
    public class RankingTests
    {
        private static readonly string[] Tables = { "ranking_abc.tsv", "ranking_rank.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            RankingFuncs.Register(funcs);
            Assert.Equal(8, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 8 * 3, "照合した行数: " + n);
        }
    }
}
