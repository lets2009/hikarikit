using System;
using MileageTechno.HikariKit.Validate;
using Xunit;

namespace HikariKitTests
{
    /// <summary>文字の種類（IsCharset）とマスクの文字の種類の境目の前後の文字</summary>
    public class CharClassTests
    {
        private static string S(int cp)
        {
            return char.ConvertFromUtf32(cp);
        }

        // 種類ごとの（入る文字, 入らない文字の一覧：境目の前後）
        private static void Check(int bit, int[] good, int[] bad)
        {
            foreach (int g in good) Assert.True(ValueCheck.IsCharset(S(g), bit), "bit " + bit + " good U+" + g.ToString("X"));
            foreach (int b in bad) Assert.False(ValueCheck.IsCharset(S(b), bit), "bit " + bit + " bad U+" + b.ToString("X"));
        }

        [Fact]
        public void 文字の種類の境目()
        {
            Check(1, new[] { 0x30, 0x39 }, new[] { 0x2F, 0x3A, 0x41 });
            Check(2, new[] { 0x41, 0x5A }, new[] { 0x40, 0x5B, 0x61 });
            Check(4, new[] { 0x61, 0x7A }, new[] { 0x60, 0x7B, 0x41 });
            Check(8, new[] { 0x21, 0x2F, 0x3A, 0x40, 0x5B, 0x60, 0x7B, 0x7E }, new[] { 0x20, 0x7F, 0x30, 0x39, 0x41, 0x5A, 0x61, 0x7A });
            Check(16, new[] { 0x20 }, new[] { 0x21, 0x1F });
            Check(32, new[] { 0x30A1, 0x30F6, 0x30FB, 0x30FC }, new[] { 0x30A0, 0x30F7, 0x30FA, 0x30FD, 0x3042 });
            Check(64, new[] { 0x3041, 0x3096, 0x30FC }, new[] { 0x3040, 0x3097, 0x30FB, 0x30FD, 0x30A2 });
            Check(128, new[] { 0xFF61, 0xFF9F }, new[] { 0xFF60, 0xFFA0, 0x30A2 });
            Check(256, new[] { 0x3000 }, new[] { 0x2FFF, 0x3001 });
            Check(512, new[] { 0xFF10, 0xFF19, 0xFF21, 0xFF3A, 0xFF41, 0xFF5A }, new[] { 0xFF0F, 0xFF1A, 0xFF20, 0xFF3B, 0xFF40, 0xFF5B, 0x30 });
            Check(1024, new[] { 0x4E00, 0x9FFF, 0x3400, 0x4DBF, 0x3005, 0x3006 }, new[] { 0x4DC0, 0x4DFF, 0xA000, 0x33FF, 0x3004, 0x3007, 0x30 });
        }

        private static void Mask(string mask, int[] good, int[] bad)
        {
            foreach (int g in good) Assert.True(ValueCheck.MatchesMask(S(g), mask), mask + " good U+" + g.ToString("X"));
            foreach (int b in bad) Assert.False(ValueCheck.MatchesMask(S(b), mask), mask + " bad U+" + b.ToString("X"));
        }

        [Fact]
        public void マスクの文字の種類の境目()
        {
            Mask("9", new[] { 0x30, 0x39 }, new[] { 0x2F, 0x3A, 0x41 });
            Mask("A", new[] { 0x41, 0x5A }, new[] { 0x40, 0x5B, 0x61 });
            Mask("a", new[] { 0x61, 0x7A }, new[] { 0x60, 0x7B, 0x41 });
            Mask("Z", new[] { 0x41, 0x5A, 0x61, 0x7A }, new[] { 0x40, 0x5B, 0x60, 0x7B, 0x30 });
            Mask("N", new[] { 0x30, 0x39, 0x41, 0x5A, 0x61, 0x7A }, new[] { 0x2F, 0x3A, 0x40, 0x5B, 0x60, 0x7B });
            Mask("*", new[] { 0x30, 0x3042, 0x1F600 }, new int[0]);
            Mask("K", new[] { 0x30A1, 0x30F6, 0x30FB, 0x30FC }, new[] { 0x30A0, 0x30F7, 0x30FA, 0x30FD, 0x30 });
        }
    }
}
