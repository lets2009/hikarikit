using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;
using Xunit;

namespace HikariKitTests
{
    /// <summary>1 文字（文字列）の CP932 の部品</summary>
    public class Cp932CharTests
    {
        [Fact]
        public void 文字列の1文字のバイト列と幅()
        {
            Assert.Equal(new byte[] { 0x82, 0xA0 }, Cp932.EncodeChar("あ"));
            Assert.Equal(2, Cp932.CharWidth("あ"));
            Assert.Equal(1, Cp932.CharWidth("a"));
            Assert.Null(Cp932.CharWidth("😀"));
            Assert.Throws<HikariKitException>(() => Cp932.EncodeChar("ab"));
            Assert.Throws<HikariKitException>(() => Cp932.CharWidth(""));
        }
    }
}
