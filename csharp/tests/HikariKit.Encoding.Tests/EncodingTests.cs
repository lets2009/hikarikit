using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;
using Xunit;

namespace HikariKitTests
{
    public class EncodingTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            EncodingFuncs.Register(t);
            Assert.Equal(18, t.Count);
            int n = WireVectors.CheckAll(t, new[] { "encoding_utf.tsv", "encoding_cp932.tsv", "encoding_ebcdic.tsv", "encoding_custom.tsv" });
            Assert.True(n > 100);
            System.Console.WriteLine("encoding 照合 " + n + " 行");
        }

        [Fact]
        public void CP932の変換()
        {
            Assert.Equal(new byte[] { 0xFB, 0xFC }, Cp932.Encode("髙", 0));
            Assert.Equal(new byte[] { 0x87, 0x40 }, Cp932.Encode("①", 0));
            Assert.Equal("あ", Cp932.Decode(new byte[] { 0x82, 0xA0 }, 0));
            Assert.Equal(1, Cp932.FindUnconvertible("a😀"));
        }

        [Fact]
        public void 不正な入力のエラー()
        {
            HikariKitException e = Assert.Throws<HikariKitException>(() => Utf8.Decode(new byte[] { 0x61, 0xFF }));
            Assert.Equal(HikariKitErrorKind.Invalid, e.Kind);
            Assert.Equal("1", e.Where);
            Assert.Equal("!INVALID@map:1", Assert.Throws<HikariKitException>(() => CharConvert.ApplyReplaceTable("a", "x")).Code);
            Assert.Equal("!INVALID", Assert.Throws<HikariKitException>(() => Ebcdic.Encode("a", 1, 0)).Code);
        }

        [Fact]
        public void EBCDICとBOM()
        {
            Assert.Equal(new byte[] { 0xC1 }, Ebcdic.Encode("A", 37, 0));
            Assert.Equal("utf8", Bom.Detect(new byte[] { 0xEF, 0xBB, 0xBF, 0x61 }));
            Assert.Equal(new byte[] { 0x61 }, Bom.Strip(new byte[] { 0xEF, 0xBB, 0xBF, 0x61 }));
            Assert.Equal(1, Custom.CheckTable("so=0E;si=0F;s:41=U+0041"));
        }
    }
}
