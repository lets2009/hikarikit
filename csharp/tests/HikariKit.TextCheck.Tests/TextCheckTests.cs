using System.Collections.Generic;
using HikariKitRunner;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.TextCheck;
using Xunit;

namespace HikariKitTests
{
    public class TextCheckTests
    {
        [Fact]
        public void 全関数の正解表()
        {
            var t = new Dictionary<string, Fn>();
            TextCheckFuncs.Register(t);
            Assert.Equal(22, t.Count);
            Assert.True(WireVectors.CheckAll(t, new[] { "text_check_kind.tsv", "text_check_clean.tsv" }) > 100);
        }

        [Fact]
        public void 文字の検査()
        {
            Assert.True(Kind.IsZenkakuKana("カタカナ", 0));
            Assert.False(Kind.IsZenkakuKana("", 0));
            Assert.Equal(1, Kind.FindNonbmp("a𠮷"));
            Assert.Equal(2, Kind.JisLevel("亜"));
            Assert.True(Kind.IsEmail("a@example.com", false));
            Assert.Equal("123-4567", Kind.FormatPostalCode("1234567", true));
        }

        [Fact]
        public void 文字の整えとエラー()
        {
            Assert.Equal("a b", Clean.SqueezeSpaces("a   b", 0, 0));
            Assert.Equal("﻿x", Clean.AddBom("x"));
            Assert.Equal("!INVALID", Assert.Throws<HikariKitException>(() => Kind.IsAlnum("a", 3)).Code);
            Assert.Equal("!INVALID", Assert.Throws<HikariKitException>(() => Kind.JisLevel("ab")).Code);
        }
    }
}
