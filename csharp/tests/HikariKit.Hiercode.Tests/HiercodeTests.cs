using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Hiercode;
using Xunit;

namespace MileageTechno.HikariKit.Hiercode.Tests
{
    public class HiercodeTests
    {
        private static readonly string[] Tables = { "hiercode_basic.tsv", "hiercode_convert.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            HiercodeFuncs.Register(funcs);
            Assert.Equal(11, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 11 * 3, "照合した行数: " + n);
        }
    }
}
