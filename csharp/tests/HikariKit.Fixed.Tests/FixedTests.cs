using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Fixed;
using Xunit;

namespace HikariKitTests
{
    public class FixedTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            FixedFuncs.Register(t);
            Assert.Equal(11, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "fixed_width.tsv", "fixed_pad.tsv", "fixed_record.tsv" }) > 100);
        }

        [Fact]
        public void 幅と埋め()
        {
            Assert.Equal(8, Width.ByteLength("あいう a", 0));
            Assert.Equal("あい", Width.Truncate("あいう", 5, 0));
            Assert.Equal("ab   ", Pad.Ljust("ab", 5, " ", 0, 0));
            Assert.Equal("-0012", Pad.ZeroPad(-12, 5, 1));
            Assert.Equal("!RANGE", Assert.Throws<HikariKitException>(() => Pad.Ljust("あいう", 4, " ", 0, 0)).Code);
        }

        [Fact]
        public void レコード()
        {
            Assert.Equal(10, FixedRecord.RecordLength("A:1:4:X,B:5:6:M"));
            List<string[]> r = FixedRecord.Split("ab  あい ", "A:1:4:X,B:5:5:C");
            Assert.Equal("ab", r[0][1]);
            Assert.Equal("!INVALID@1", Assert.Throws<HikariKitException>(() => FixedRecord.RecordLength("")).Code);
        }
    }
}
