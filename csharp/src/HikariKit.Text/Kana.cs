using System;
using System.Text;

namespace MileageTechno.HikariKit.Text
{
    /// <summary>変換する文字の種類（組み合わせて使う）</summary>
    [Flags]
    public enum KanaFlags
    {
        /// <summary>英数字（Ａ-Ｚ ａ-ｚ ０-９ ⇔ A-Z a-z 0-9）</summary>
        Alnum = 1,
        /// <summary>英数字以外の記号（！-～ ⇔ !-~。＼⇔\、～⇔~ のとおりコード位置で対応）</summary>
        Symbol = 2,
        /// <summary>空白（全角空白 U+3000 ⇔ 半角空白）</summary>
        Space = 4,
        /// <summary>カタカナ（ア ⇔ ｱ、ガ ⇔ ｶﾞ、「」、。・ー゛゜ ⇔ ｢｣､｡･ｰﾞﾟ）</summary>
        Kana = 8,
        /// <summary>全部</summary>
        All = 15
    }

    /// <summary>
    /// 全角⇔半角、ひらがな⇔カタカナの変換。
    /// どの関数も、変換の対象でない文字（漢字など）はそのまま残す。サロゲートペア（𠮷 など）も壊さない。
    /// </summary>
    public static class Kana
    {
        // U+FF61〜U+FF9D の半角カナに対応する全角の文字
        internal const string FullOfHalf =
            "。「」、・ヲァィゥェォャュョッーアイウエオカキクケコサシスセソタチツテトナニヌネノハヒフヘホマミムメモヤユヨラリルレロワン";
        internal const char HalfDakuten = 'ﾞ';
        internal const char HalfHandakuten = 'ﾟ';

        /// <summary>全角の文字に対応する半角カナ（U+FF61〜U+FF9D）。無ければ 0</summary>
        internal static char HalfOf(int full)
        {
            if (full >= 0x10000) return (char)0;
            int i = FullOfHalf.IndexOf((char)full);
            return i < 0 ? (char)0 : (char)(0xFF61 + i);
        }

        /// <summary>全角カナを半角にする。濁点つきは 2 文字。変換できなければ null</summary>
        internal static string HalfKana(int c)
        {
            char h = HalfOf(c);
            if (h != 0)
            {
                return h.ToString();
            }
            switch (c)
            {
                case 0x30F4: return "ｳﾞ"; // ヴ → ｳﾞ
                case 0x30F7: return "ﾜﾞ"; // ヷ → ﾜﾞ
                case 0x30FA: return "ｦﾞ"; // ヺ → ｦﾞ
                case 0x309B: // ゛
                case 0x3099: // 結合用の濁点
                    return HalfDakuten.ToString();
                case 0x309C: // ゜
                case 0x309A: // 結合用の半濁点
                    return HalfHandakuten.ToString();
                default:
                    break;
            }
            // ガ〜ド（カ〜トの次の文字）、バ〜ボ・パ〜ポ
            if (c >= 0x30AC && c <= 0x30C9 && IsVoicedKa(c))
            {
                return HalfOf(c - 1) + "ﾞ";
            }
            if (c >= 0x30CF && c <= 0x30DD)
            {
                int k = (c - 0x30CF) % 3;
                int basis = c - k;
                if (k == 1)
                {
                    return HalfOf(basis) + "ﾞ";
                }
                if (k == 2)
                {
                    return HalfOf(basis) + "ﾟ";
                }
            }
            return null;
        }

        // カ行〜タ行の濁音か（ガ ギ グ ゲ ゴ ザ … ド）
        private static bool IsVoicedKa(int c)
        {
            if (c <= 0x30C2)
            {
                return (c - 0x30AB) % 2 == 1;
            }
            return c == 0x30C5 || c == 0x30C7 || c == 0x30C9;
        }

        /// <summary>半角カナ＋濁点・半濁点を 1 文字の全角にできればその文字、できなければ 0</summary>
        internal static int Combine(char half, char mark)
        {
            int i = half - 0xFF61;   // 呼ぶ側が U+FF61〜U+FF9D の半角カナだけを渡す
            int full = FullOfHalf[i];
            if (mark == HalfDakuten)
            {
                if (full == 0x30A6) return 0x30F4; // ウ → ヴ
                if (full == 0x30EF) return 0x30F7; // ワ → ヷ
                if (full == 0x30F2) return 0x30FA; // ヲ → ヺ
                if ((full >= 0x30AB && full <= 0x30C1 && (full - 0x30AB) % 2 == 0)
                    || full == 0x30C4 || full == 0x30C6 || full == 0x30C8)
                {
                    return full + 1;
                }
                if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0)
                {
                    return full + 1;
                }
            }
            else if (mark == HalfHandakuten)
            {
                if (full >= 0x30CF && full <= 0x30DB && (full - 0x30CF) % 3 == 0)
                {
                    return full + 2;
                }
            }
            return 0;
        }

        private static bool IsAsciiAlnum(int a)
        {
            return (a >= '0' && a <= '9') || (a >= 'A' && a <= 'Z') || (a >= 'a' && a <= 'z');
        }

        /// <summary>全角 → 半角。flags は Alnum・Symbol・Space・Kana の組み合わせ</summary>
        public static string ToHankaku(string s, KanaFlags flags)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            var sb = new StringBuilder(s.Length);
            for (int i = 0; i < s.Length;)
            {
                int c = CodePoints.At(s, i);
                i += CodePoints.Length(c);
                if (c >= 0xFF01 && c <= 0xFF5E)
                {
                    int a = c - 0xFEE0;
                    bool alnum = IsAsciiAlnum(a);
                    if ((alnum && (flags & KanaFlags.Alnum) != 0) || (!alnum && (flags & KanaFlags.Symbol) != 0))
                    {
                        sb.Append((char)a);
                        continue;
                    }
                }
                else if (c == 0x3000)
                {
                    if ((flags & KanaFlags.Space) != 0)
                    {
                        sb.Append(' ');
                        continue;
                    }
                }
                else if ((flags & KanaFlags.Kana) != 0)
                {
                    string h = HalfKana(c);
                    if (h != null)
                    {
                        sb.Append(h);
                        continue;
                    }
                }
                CodePoints.Append(sb, c);
            }
            return sb.ToString();
        }

        /// <summary>半角 → 全角。flags は Alnum・Symbol・Space・Kana の組み合わせ。ｶﾞ のような 2 文字は 1 文字にまとめる</summary>
        public static string ToZenkaku(string s, KanaFlags flags)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            var sb = new StringBuilder(s.Length);
            for (int i = 0; i < s.Length;)
            {
                int c = CodePoints.At(s, i);
                i += CodePoints.Length(c);
                if (c >= 0x21 && c <= 0x7E)
                {
                    bool alnum = IsAsciiAlnum(c);
                    if ((alnum && (flags & KanaFlags.Alnum) != 0) || (!alnum && (flags & KanaFlags.Symbol) != 0))
                    {
                        sb.Append((char)(c + 0xFEE0));
                        continue;
                    }
                }
                else if (c == ' ')
                {
                    if ((flags & KanaFlags.Space) != 0)
                    {
                        sb.Append('　');
                        continue;
                    }
                }
                else if ((flags & KanaFlags.Kana) != 0 && c >= 0xFF61 && c <= 0xFF9D)
                {
                    if (i < s.Length)
                    {
                        int m = s[i];
                        if (m == HalfDakuten || m == HalfHandakuten)
                        {
                            int comb = Combine((char)c, (char)m);
                            if (comb != 0)
                            {
                                sb.Append((char)comb);
                                i++;
                                continue;
                            }
                        }
                    }
                    sb.Append(FullOfHalf[c - 0xFF61]);
                    continue;
                }
                else if ((flags & KanaFlags.Kana) != 0 && c == HalfDakuten)
                {
                    sb.Append('゛');
                    continue;
                }
                else if ((flags & KanaFlags.Kana) != 0 && c == HalfHandakuten)
                {
                    sb.Append('゜');
                    continue;
                }
                CodePoints.Append(sb, c);
            }
            return sb.ToString();
        }

        /// <summary>ひらがな → カタカナ（ぁ〜ゖ、ゝゞ）。半角カナにはしない</summary>
        public static string HiraganaToKatakana(string s)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            var sb = new StringBuilder(s.Length);
            foreach (char c in s)
            {
                sb.Append(HiraToKata(c));
            }
            return sb.ToString();
        }

        /// <summary>カタカナ → ひらがな（ァ〜ヶ、ヽヾ）。ヷヸヹヺ・半角カナはそのまま</summary>
        public static string KatakanaToHiragana(string s)
        {
            if (s == null) throw new ArgumentNullException(nameof(s));
            var sb = new StringBuilder(s.Length);
            foreach (char ch in s)
            {
                char c = ch;
                if ((c >= 0x30A1 && c <= 0x30F6) || c == 0x30FD || c == 0x30FE)
                {
                    c = (char)(c - 0x60);
                }
                sb.Append(c);
            }
            return sb.ToString();
        }

        internal static char HiraToKata(char c)
        {
            if ((c >= 0x3041 && c <= 0x3096) || c == 0x309D || c == 0x309E)
            {
                return (char)(c + 0x60);
            }
            return c;
        }
    }
}
