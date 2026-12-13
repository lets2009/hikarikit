using System;
using Xunit;

namespace MileageTechno.HikariKit.Text.Tests
{
    /// <summary>null を渡したときの誤り</summary>
    public class NullArgTests
    {
        [Fact]
        public void 文字列がnullなら誤り()
        {
            Assert.Throws<ArgumentNullException>(() => Cp932.FindNonCp932(null));
            Assert.Throws<ArgumentNullException>(() => Cp932.ToCp932Safe(null));
            Assert.Throws<ArgumentNullException>(() => Kana.ToHankaku(null, KanaFlags.All));
            Assert.Throws<ArgumentNullException>(() => Kana.ToZenkaku(null, KanaFlags.All));
            Assert.Throws<ArgumentNullException>(() => Kana.HiraganaToKatakana(null));
            Assert.Throws<ArgumentNullException>(() => Kana.KatakanaToHiragana(null));
            Assert.Throws<ArgumentNullException>(() => Zengin.ToZengin(null, false));
            Assert.Throws<ArgumentNullException>(() => Zengin.AccountName(null, false));
        }
    }
}
