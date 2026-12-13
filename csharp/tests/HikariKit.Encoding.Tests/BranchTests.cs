using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;
using Xunit;

namespace HikariKitTests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class BranchTests
    {
        [Fact]
        public void 変換表の項目が多すぎると範囲の外()
        {
            HikariKitException e = Assert.Throws<HikariKitException>(() => Custom.CheckTable(new string(';', 100000)));
            Assert.Equal(HikariKitErrorKind.Range, e.Kind);
        }

        [Fact]
        public void 位置の指定の範囲()
        {
            byte[] d = { 0x82, 0xA0, 0x41 };
            Assert.Throws<HikariKitException>(() => Cp932.DecodeAt(d, -1));
            Assert.Throws<HikariKitException>(() => Cp932.DecodeAt(d, 3));
            Assert.Equal("あ", Cp932.DecodeAt(d, 0).Text);
            Assert.Equal("A", Cp932.DecodeAt(d, 2).Text);
            Assert.Null(Cp932.DecodeAt(new byte[] { 0x82 }, 0).Text);
        }
    }
}
