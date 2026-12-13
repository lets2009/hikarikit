using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Tree;
using Xunit;

namespace MileageTechno.HikariKit.Tree.Tests
{
    public class TreeTests
    {
        private static readonly string[] Tables = { "tree_diag.tsv", "tree_order.tsv", "tree_query.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            TreeFuncs.Register(funcs);
            Assert.Equal(18, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 18 * 3, "照合した行数: " + n);
        }
    }
}
