using MileageTechno.HikariKit.Validate;
using Xunit;

namespace HikariKitTests
{
    /// <summary>CP932 で数えられない文字は長さの検査（minlen・len）で外れる</summary>
    public class LenKindExtraTests
    {
        [Fact]
        public void CP932に無い文字は長さの規則で不合格()
        {
            string emoji = "\U0001F600";
            Assert.Equal(142, RuleCheck.CheckValue(emoji, "minlen", new[] { "1", "1" }));
            Assert.Equal(143, RuleCheck.CheckValue(emoji, "len", new[] { "1", "1" }));
            Assert.Equal(141, RuleCheck.CheckValue(emoji, "maxlen", new[] { "9", "1" }));
            Assert.Equal(0, RuleCheck.CheckValue("あ", "len", new[] { "2", "1" }));
        }
    }
}
