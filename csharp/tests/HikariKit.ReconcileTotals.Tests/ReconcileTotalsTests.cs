using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.ReconcileTotals;
using Xunit;

namespace HikariKitTests
{
    public class ReconcileTotalsTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            ReconcileTotalsFuncs.Register(t);
            Assert.Equal(12, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "reconcile_totals_hash.tsv", "reconcile_totals_totals.tsv" }) > 100);
        }

        [Fact]
        public void SHA256の公表値()
        {
            Assert.Equal("e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855", Totals.Sha256Hex(""));
            Assert.Equal("ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", Totals.Sha256Hex("abc"));
        }

        [Fact]
        public void 合計と照合()
        {
            var t = new List<string[]> { new[] { "A", "1,000.50" }, new[] { "B", "△2.25" }, new[] { "A", "" } };
            Assert.Equal("998.25", Totals.ColumnSum(t, 2, ""));
            List<string[]> g = Totals.GroupTotals(t, 1, 2, "");
            Assert.Equal(new[] { "A", "2", "1000.50" }, g[0]);
            HikariKitException e = Assert.Throws<HikariKitException>(() => Totals.CompareTotals(new List<string[]> { new[] { "1", "sum" } }, new List<string[]>()));
            Assert.Equal(HikariKitErrorKind.Protocol, e.Kind);
        }
    }
}
