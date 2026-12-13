using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Codemap;
using Xunit;

namespace HikariKitTests
{
    public class CodemapTests
    {
        private static List<string[]> Map(params string[] pairs)
        {
            var m = new List<string[]>();
            for (int i = 0; i < pairs.Length; i += 2) m.Add(new[] { pairs[i], pairs[i + 1] });
            return m;
        }

        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            CodemapFuncs.Register(t);
            Assert.Equal(12, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "codemap_apply.tsv", "codemap_check.tsv" }) > 100);
        }

        [Fact]
        public void 適用と見つからないとき()
        {
            List<string[]> m = Map("A", "1", "B", "2");
            Assert.Equal("1", CodeMap.Apply("a", m, "fold=4"));
            Assert.Equal("Z", CodeMap.Apply("Z", m, "missing=1"));
            Assert.Equal("?", CodeMap.Apply("Z", m, "missing=3;default=?"));
            HikariKitException e = Assert.Throws<HikariKitException>(() => CodeMap.Apply("Z", m, ""));
            Assert.Equal(HikariKitErrorKind.Invalid, e.Kind);
        }

        [Fact]
        public void 変換表の検査と循環()
        {
            List<string[]> m = Map("A", "B", "B", "A", "C", "D");
            Assert.Equal(2, CodeMap.FindCycles(m, "").Count);
            Assert.Equal("6", CodeMap.Check(m, "")[0][3]);
            Assert.Equal(new[] { "B", "A" }, CodeMap.Invert(Map("A", "B", "X", "Y"), "")[0]);
        }
    }
}
