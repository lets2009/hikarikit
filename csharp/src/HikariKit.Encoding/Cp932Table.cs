using System;
using System.Collections.Generic;
using System.Globalization;

namespace MileageTechno.HikariKit.CharEncoding
{
    /// <summary>
    /// CP932（Windows の Shift_JIS）の表と 1 文字の変換（Python の <c>_cp932.py</c> の写し）。表は <c>EncodingTables.cs</c>（tools/embed_encoding.py の生成物）から読む。
    /// 2 バイト文字は表（バイト列 → Unicode の BMP の 1 文字）。1 バイト文字は規則: 00〜7F はそのまま、A1〜DF は U+FF61〜FF9F。
    /// 80・A0・FD〜FF は使わない。同じ字が複数のコードに当たるときは「JIS の区（81〜84・88〜EA）→ NEC 13 区（87）→ IBM 拡張（FA〜FC）→ NEC 選定 IBM 拡張（ED・EE）」の順で最初のものを書き込みに使う。
    /// </summary>
    internal static class Cp932Table
    {
        /// <summary>2 バイトのコード → Unicode の 1 文字（BMP）</summary>
        internal static readonly Dictionary<int, int> Dec = new Dictionary<int, int>();

        /// <summary>Unicode → 2 バイトのコード（同じ字は上の順で最初のもの）</summary>
        internal static readonly Dictionary<int, int> Enc = new Dictionary<int, int>();

        static Cp932Table()
        {
            string[] lines = string.Concat(Cp932Data.Parts).Split('\n');
            foreach (string line in lines)
            {
                if (line.Length == 0 || line[0] == '#') continue;
                string[] p = line.Split(' ');
                int code = int.Parse(p[0], NumberStyles.HexNumber, CultureInfo.InvariantCulture);
                int uni = int.Parse(p[1], NumberStyles.HexNumber, CultureInfo.InvariantCulture);
                int n = int.Parse(p[2], NumberStyles.None, CultureInfo.InvariantCulture);
                for (int k = 0; k < n; k++) Dec[code + k] = uni + k;
            }
            // 順位（rank, code）の小さいものを残す
            foreach (KeyValuePair<int, int> kv in Dec)
            {
                int old;
                if (!Enc.TryGetValue(kv.Value, out old) || Less(kv.Key, old)) Enc[kv.Value] = kv.Key;
            }
        }

        private static int Rank(int code)
        {
            int a = code >> 8;
            if (a == 0x87) return 1;
            if (a >= 0xFA && a <= 0xFC) return 2;
            if (a == 0xED || a == 0xEE) return 3;
            return 0;
        }

        private static bool Less(int a, int b)
        {
            int ra = Rank(a), rb = Rank(b);
            return ra < rb || (ra == rb && a < b);
        }

        /// <summary>1 文字（コードポイント）→ CP932 のバイト列（表せなければ null）</summary>
        internal static byte[] EncodeChar(int o)
        {
            if (o < 0x80) return new byte[] { (byte)o };
            if (o >= 0xFF61 && o <= 0xFF9F) return new byte[] { (byte)(o - 0xFF61 + 0xA1) };
            int code;
            if (!Enc.TryGetValue(o, out code)) return null;
            return new byte[] { (byte)(code >> 8), (byte)(code & 0xFF) };
        }

        /// <summary>CP932 のバイト数（1 か 2）。表せない文字は 0</summary>
        internal static int Width(int o)
        {
            if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) return 1;
            return Enc.ContainsKey(o) ? 2 : 0;
        }

        private static bool IsLead(int b)
        {
            return (b >= 0x81 && b <= 0x9F) || (b >= 0xE0 && b <= 0xFC);
        }

        private static bool IsTrail(int b)
        {
            return (b >= 0x40 && b <= 0x7E) || (b >= 0x80 && b <= 0xFC);
        }

        /// <summary>data[i] からの先頭の 1 文字のコードポイント（読めなければ −1）。length は使うバイト数（読めないときは読み飛ばす長さ）</summary>
        internal static int DecodeAt(byte[] data, int i, out int length)
        {
            int b = data[i];
            if (b < 0x80) { length = 1; return b; }
            if (b >= 0xA1 && b <= 0xDF) { length = 1; return b - 0xA1 + 0xFF61; }
            if (IsLead(b))
            {
                if (i + 1 >= data.Length) { length = 1; return -1; }
                int t = data[i + 1];
                if (!IsTrail(t)) { length = 1; return -1; }
                int u;
                if (!Dec.TryGetValue((b << 8) | t, out u)) { length = 2; return -1; }
                length = 2;
                return u;
            }
            length = 1;
            return -1;
        }
    }
}
