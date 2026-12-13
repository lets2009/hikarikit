using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.ReconcileTotals;
using Xunit;

namespace HikariKitTests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class ReconcileTotalsBranchTests
    {
        [Fact]
        public void 列の指定に種類が無いと誤り()
        {
            var table = new List<string[]> { new[] { "1" } };
            Assert.Throws<HikariKitException>(() => Totals.ControlTotals(table, "cols=1", ""));
            Assert.NotNull(Totals.ControlTotals(table, "cols=1:sum", ""));
        }
    }
}
