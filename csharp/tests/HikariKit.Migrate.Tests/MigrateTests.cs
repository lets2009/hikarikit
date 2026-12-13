using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Migrate;
using Xunit;

namespace HikariKitTests
{
    public class MigrateTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            MigrateFuncs.Register(t);
            Assert.Equal(18, t.Count);
            int n = WireVectors.CheckAll(t, new[]
            {
                "migrate_number.tsv", "migrate_text.tsv", "migrate_blank_bool.tsv", "migrate_convert_value.tsv", "migrate_convert_table.tsv",
            });
            Assert.True(n > 2000);
        }

        [Fact]
        public void 数のゆれ()
        {
            Assert.Equal("-1234.5", MigrateValue.ParseNumber("△1,234.50", 2));
            Assert.Equal("1234", MigrateValue.ParseNumber("￥１，２３４円", 0));
            Assert.Equal("12.35", MigrateValue.SetScale("12.345", 2, 1));
            Assert.True(MigrateValue.IsBlank(" N/A "));
            Assert.True(MigrateValue.ParseBool("○").Value);
            Assert.Null(MigrateValue.ParseBool("-"));
        }

        [Fact]
        public void エラーの種類()
        {
            HikariKitException e = Assert.Throws<HikariKitException>(() => MigrateValue.ParseNumber("abc", 0));
            Assert.Equal(HikariKitErrorKind.Parse, e.Kind);
            e = Assert.Throws<HikariKitException>(() => MigrateValue.FitInt("300", 8, false));
            Assert.Equal(HikariKitErrorKind.Range, e.Kind);
            var defs = new List<string[]> { new[] { "x", "1", "number" } };
            e = Assert.Throws<HikariKitException>(() => MigrateConvert.Apply(new List<string[]> { new[] { "abc" } }, defs, ""));
            Assert.Equal("1:1", e.Where);
            Assert.Equal("!INVALID@1:1", e.Code);
        }

        [Fact]
        public void 表の一括変換()
        {
            var defs = new List<string[]> { new[] { "金額", "2", "number", "0" }, new[] { "コード", "1", "pad", "5", "0", "L" } };
            var tbl = new List<string[]> { new[] { "12", "1,500" } };
            List<string[]> r = MigrateConvert.Apply(tbl, defs, "");
            Assert.Equal(new[] { "1500", "00012" }, r[0]);
        }
    }
}
