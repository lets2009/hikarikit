using System.Collections.Generic;
using MileageTechno.HikariKit.Validate;
using Xunit;

namespace HikariKitTests
{
    /// <summary>誤りの一覧の理由ごとの集計。知らない番号の理由は空</summary>
    public class SummaryExtraTests
    {
        [Fact]
        public void 知らない番号の理由は空()
        {
            var rows = new List<string[]> { new[] { "1", "2", "999", "x", "v" }, new[] { "2", "2", "999", "x", "w" } };
            IList<string[]> s = TableCheck.Summary(rows);
            Assert.Single(s);
            Assert.Equal(new[] { "999", "", "2" }, s[0]);
        }
    }
}
