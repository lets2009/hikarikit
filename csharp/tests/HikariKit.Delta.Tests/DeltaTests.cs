using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Delta;
using Xunit;

namespace HikariKitTests
{
    public class DeltaTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            DeltaFuncs.Register(t);
            Assert.Equal(7, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "delta_diff.tsv" }) > 100);
        }

        [Fact]
        public void 追加変更削除()
        {
            var before = new List<string[]> { new[] { "1", "a", "10" }, new[] { "2", "b", "20" }, new[] { "3", "c", "30" } };
            var after = new List<string[]> { new[] { "1", "a", "10.0" }, new[] { "2", "B", "20" }, new[] { "4", "d", "40" } };
            Assert.Equal(new List<int> { 1, 1, 1, 1 }, DeltaDiff.Summary(before, after, "key=1;num=3"));
            Assert.Equal(new List<int> { 1, 2, 1, 0 }, DeltaDiff.Summary(before, after, "key=1"));
            List<string[]> d = DeltaDiff.Diff(before, after, "key=1;num=3");
            Assert.Equal(new[] { "C", "2", "b", "B", "2" }, d[0]);
            Assert.False(DeltaDiff.IsSame(before, after, "key=1"));
        }

        [Fact]
        public void 同じキーと指定の誤り()
        {
            var t = new List<string[]> { new[] { "1", "a" }, new[] { "1", "b" } };
            HikariKitException e = Assert.Throws<HikariKitException>(() => DeltaDiff.Summary(t, t, "key=1"));
            Assert.Equal("before:2", e.Where);
            e = Assert.Throws<HikariKitException>(() => DeltaDiff.Summary(t, t, ""));
            Assert.Equal("key", e.Where);
        }
    }
}
