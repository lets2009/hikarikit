using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.Dates;
using MileageTechno.HikariKit.Migrate;
using Xunit;

namespace HikariKitTests
{
    /// <summary>分岐の網羅（正解表では作りにくい入力）</summary>
    public class MigrateBranchTests
    {
        [Fact]
        public void 限度の表の数字が数字でないか長すぎると誤り()
        {
            var table = new List<string[]> { new[] { "x" } };
            Assert.Throws<HikariKitException>(() => MigrateConvert.FindOverflow(table, new List<string[]> { new[] { "1", "chars", "a" } }, ""));
            Assert.Throws<HikariKitException>(() => MigrateConvert.FindOverflow(table, new List<string[]> { new[] { "1", "chars", "1234567890" } }, ""));
            Assert.Empty(MigrateConvert.FindOverflow(table, new List<string[]> { new[] { "1", "chars", "5" } }, ""));
        }

        [Fact]
        public void 誤りの種類と場所の書き方()
        {
            Assert.Equal("!RANGE", MigrateCore.CodeOf(new HikariKitDateException(HikariKitDateErrorKind.Range, "r")));
            Assert.Equal("!PARSE", MigrateCore.CodeOf(new HikariKitDateException(HikariKitDateErrorKind.Parse, "p")));
            Assert.Equal("!INVALID", MigrateCore.CodeOf(new HikariKitDateException(HikariKitDateErrorKind.Invalid, "i")));
            Assert.Equal("!INVALID", MigrateCore.CodeOf(new HikariKitException(HikariKitErrorKind.Invalid, "i", null)));
            Assert.Equal("!INVALID@2:3", MigrateCore.CodeOf(new HikariKitException(HikariKitErrorKind.Invalid, "i", "2:3")));
            Assert.Equal(HikariKitErrorKind.Range, MigrateCore.At(new HikariKitDateException(HikariKitDateErrorKind.Range, "r"), "1:1").Kind);
            Assert.Equal(HikariKitErrorKind.Invalid, MigrateCore.At(new HikariKitDateException(HikariKitDateErrorKind.Parse, "p"), "1:1").Kind);
            Assert.Equal(HikariKitErrorKind.Invalid, MigrateCore.At(new HikariKitDateException(HikariKitDateErrorKind.Invalid, "i"), "1:1").Kind);
            Assert.Equal("1:1", MigrateCore.At(new HikariKitException(HikariKitErrorKind.Protocol, "x", null), "1:1").Where);
            Assert.Equal(HikariKitErrorKind.Protocol, MigrateCore.At(new HikariKitException(HikariKitErrorKind.Protocol, "x", null), "1:1").Kind);
        }

        [Fact]
        public void コードポイント順の比べ方()
        {
            string astral = "\U0001F600";
            Assert.True(MigrateCore.CompareCp(astral, "Ａ") > 0);
            Assert.True(MigrateCore.CompareCp("Ａ", astral) < 0);
            Assert.True(MigrateCore.CompareCp("a", "b") < 0);
            Assert.True(MigrateCore.CompareCp("b", "a") > 0);
            Assert.Equal(0, MigrateCore.CompareCp("ab", "ab"));
            Assert.True(MigrateCore.CompareCp("a", "ab") < 0);
            Assert.True(MigrateCore.CompareCp("ab", "a") > 0);
        }

        [Fact]
        public void 数の読み取りの3桁区切りの誤りとサロゲート()
        {
            Assert.Throws<HikariKitException>(() => MigrateCore.ReadNumber("1,abc"));
            Assert.Throws<HikariKitException>(() => MigrateCore.ReadNumber("1,23"));
            MigrateCore.ReadNumber("1,234");
            MigrateCore.SurrogateFree("a\U0001F600b");
            Assert.Throws<HikariKitException>(() => MigrateCore.SurrogateFree("\uD83Dx"));
            Assert.Throws<HikariKitException>(() => MigrateCore.SurrogateFree("\uDE00"));
        }
    }
}
