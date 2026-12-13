using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Validate;
using Xunit;

namespace HikariKitTests
{
    public class ValidateTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            ValidateFuncs.Register(t);
            Assert.Equal(19, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "validate_value.tsv", "validate_rule.tsv", "validate_table.tsv" }) > 500);
        }

        [Fact]
        public void 値の形()
        {
            Assert.True(ValueCheck.IsDate("2026-12-11", 0));
            Assert.False(ValueCheck.IsDate("2026-02-30", 0));
            Assert.True(ValueCheck.IsDate("20261211", 1));
            Assert.True(ValueCheck.IsDecimal("123.45", 5, 2));
            Assert.True(ValueCheck.MatchesMask("123-4567", "999-9999"));
            Assert.Equal(0, ValueCheck.CompareDecimal("1,000", "1000.00"));
        }

        [Fact]
        public void 規則と表の検査()
        {
            Assert.Equal(0, RuleCheck.CheckValue("12", "int", new string[0]));
            Assert.Equal(111, RuleCheck.CheckValue("1x", "int", new string[0]));
            var rules = new List<string[]> { new[] { "1", "required" }, new[] { "2", "int" } };
            var tbl = new List<string[]> { new[] { "", "a" } };
            List<string[]> errs = TableCheck.Check(tbl, rules, "");
            Assert.Equal(2, errs.Count);
            Assert.Equal("101", errs[0][2]);
            HikariKitException e = Assert.Throws<HikariKitException>(() => TableCheck.Summary(new List<string[]> { new[] { "1" } }));
            Assert.Equal(HikariKitErrorKind.Protocol, e.Kind);
        }

        [Fact]
        public void 行の間と合計()
        {
            var tbl = new List<string[]> { new[] { "7", "3", "4" }, new[] { "12", "3", "4" } };
            var rr = new List<string[]> { new[] { "sumeq", "1", "2", "3" } };
            List<string[]> r = TableCheck.CheckRows(tbl, rr, "");
            Assert.Single(r);
            Assert.Equal("2", r[0][0]);
            Assert.Equal("186", r[0][2]);
        }
    }
}
