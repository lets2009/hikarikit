using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DecimalFormat;
using Xunit;

namespace HikariKitTests
{
    public class DecimalFormatTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            DecimalFormatFuncs.Register(t);
            Assert.Equal(9, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "decimal_format_packed.tsv", "decimal_format_zoned.tsv", "decimal_format_binary.tsv" }) > 100);
        }

        [Fact]
        public void 変換の例()
        {
            Assert.Equal(new byte[] { 0x12, 0x34, 0x5D }, Packed.Encode(-12345, 5, true, 0, 0));
            Assert.Equal(-12345, Packed.Decode(new byte[] { 0x12, 0x34, 0x5D }, 0, true));
            Assert.False(Packed.IsValid(new byte[] { 0x1A, 0x3C }, 0, true));
            Assert.Equal(new byte[] { 0xF1, 0xF2, 0xD3 }, Zoned.Encode(-123, 3, true, 0, 0, 0));
            Assert.Equal(new byte[] { 0x00, 0x01 }, Binary.Encode(1, 4, false, 0, 0, 0));
            Assert.Equal(new byte[] { 0x01, 0x00 }, Binary.Encode(1, 4, false, 1, 0, 0));
            Assert.Equal(HikariKitErrorKind.Parse, Assert.Throws<HikariKitException>(() => Binary.Decode(new byte[1], 4, true, 0, 0, false)).Kind);
        }
    }
}
