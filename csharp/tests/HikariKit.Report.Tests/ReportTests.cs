using System.Collections.Generic;
using HikariKitRunner;
using HikariKitRunner.Tests;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Report;
using Xunit;

namespace MileageTechno.HikariKit.Report.Tests
{
    public class ReportTests
    {
        private static readonly string[] Tables = { "report_break.tsv", "report_format.tsv", "report_page.tsv" };

        [Fact]
        public void 全関数の正解表()
        {
            var funcs = new Dictionary<string, Fn>();
            ReportFuncs.Register(funcs);
            Assert.Equal(10, funcs.Count);
            int n = WireVectors.Check(Tables, funcs);
            Assert.True(n > 10 * 3, "照合した行数: " + n);
        }
    }
}
