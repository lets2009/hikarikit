using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.CharEncoding;

namespace MileageTechno.HikariKit.TextCheck
{
    /// <summary>
    /// 文字の検査。<c>Is*</c> は空の文字列なら false。位置を返す関数は、無ければ −1。flags は足し合わせる整数（決めたビット以外は !INVALID）。
    /// 文字の位置は「文字（コードポイント）の 0 始まり」（𠮷 も 1 文字）。依存は文字コード（CP932 の表。検査の 3 関数だけ）
    /// </summary>
    public static class Kind
    {
        private const int SpaceFull = 0x3000;
        private const int SpaceHalf = 0x20;

        internal static readonly HashSet<int> Invisible = MakeInvisible();

        private static HashSet<int> MakeInvisible()
        {
            var h = new HashSet<int> { 0xAD, 0x061C, 0x180E, 0xFEFF };
            for (int i = 0x200B; i < 0x2010; i++) h.Add(i);
            for (int i = 0x202A; i < 0x202F; i++) h.Add(i);
            for (int i = 0x2060; i < 0x2065; i++) h.Add(i);
            for (int i = 0x2066; i < 0x2070; i++) h.Add(i);
            return h;
        }

        private static bool ZKana(int o)
        {
            return (o >= 0x30A1 && o <= 0x30FA) || (o >= 0x30FC && o <= 0x30FE);
        }

        private static bool HKana(int o)
        {
            return o >= 0xFF66 && o <= 0xFF9F;
        }

        private static bool Hira(int o)
        {
            return (o >= 0x3041 && o <= 0x3096) || o == 0x309D || o == 0x309E || o == 0x30FC;
        }

        internal static void FlagsOk(int flags, int mx)
        {
            if (flags < 0 || flags > mx) throw Fail.Invalid(null, "flags が不正です", TextCheckErrorCodes.BadFlags);
        }

        private static bool AlnumCh(int o, int width, bool letters)
        {
            bool half = (o >= 0x30 && o <= 0x39) || (letters && ((o >= 0x41 && o <= 0x5A) || (o >= 0x61 && o <= 0x7A)));
            bool full = (o >= 0xFF10 && o <= 0xFF19) || (letters && ((o >= 0xFF21 && o <= 0xFF3A) || (o >= 0xFF41 && o <= 0xFF5A)));
            if (width == 0) return half;
            if (width == 1) return full;
            return half || full;
        }

        /// <summary>CP932 の 2 バイトのコード（無い・1 バイト文字は −1）</summary>
        private static int Code(int c)
        {
            byte[] b = Cp932.EncodeChar(c);
            if (b == null || b.Length != 2) return -1;
            return (b[0] << 8) | b[1];
        }

        private static int Level(int o)
        {
            if (o < 0x80 || (o >= 0xFF61 && o <= 0xFF9F)) return 0;
            int code = Code(o);
            if (code < 0) return -1;
            int lead = code >> 8, trail = code & 0xFF;
            int row = (lead - (lead <= 0x9F ? 0x81 : 0xC1)) * 2 + 1 + (trail >= 0x9F ? 1 : 0);
            if (row >= 1 && row <= 8) return 1;
            if (row >= 16 && row <= 47) return 2;
            if (row >= 48 && row <= 84) return 3;
            return 4;
        }

        internal static bool IsCtl(int o, int flags)
        {
            if ((flags & 1) != 0 && ((o >= 0 && o <= 0x1F && o != 9 && o != 10 && o != 13) || o == 0x7F || (o >= 0x80 && o <= 0x9F))) return true;
            if ((flags & 2) != 0 && (o == 9 || o == 10 || o == 13)) return true;
            if ((flags & 4) != 0 && Invisible.Contains(o)) return true;
            if ((flags & 8) != 0 && ((o >= 0xE000 && o <= 0xF8FF) || (o >= 0xF0000 && o <= 0xFFFFD) || (o >= 0x100000 && o <= 0x10FFFD))) return true;
            return false;
        }

        private static string PostalDigits(string s, int style)
        {
            if (style < 0 || style > 2) throw Fail.Invalid(null, "形の番号が不正です", ComErrorCodes.BadEnum);
            string d;
            if (s.Length == 8 && s[3] == '-' && (style == 0 || style == 2)) d = s.Substring(0, 3) + s.Substring(4);
            else if (s.Length == 7 && (style == 1 || style == 2)) d = s;
            else return null;
            foreach (char c in d) if (c < '0' || c > '9') return null;
            return d;
        }

        private const string Atext = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!#$%&'*+-/=?^_`{|}~";

        private static bool IsAtext(int c)
        {
            return c < 0x80 && Atext.IndexOf((char)c) >= 0;
        }

        private static bool IsLabelCh(int c)
        {
            return (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-';
        }

        /// <summary>全部が全角カタカナ（ァ〜ヺ・ー・ヽ・ヾ）。flags 1 空白（全角・半角）も許す・2 中黒（・）も許す</summary>
        public static bool IsZenkakuKana(string s, int flags)
        {
            try
            {
                FlagsOk(flags, 3);
                if (s.Length == 0) return false;
                foreach (int o in CodePoints.ToArray(s))
                {
                    if (ZKana(o)) continue;
                    if ((flags & 1) != 0 && (o == SpaceFull || o == SpaceHalf)) continue;
                    if ((flags & 2) != 0 && o == 0x30FB) continue;
                    return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsZenkakuKana, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>全部が半角カタカナ（ｦ〜ﾟ）。flags 1 半角空白・2 ･・4 ｡ ｢ ｣ ､（0〜7）</summary>
        public static bool IsHankakuKana(string s, int flags)
        {
            try
            {
                FlagsOk(flags, 7);
                if (s.Length == 0) return false;
                foreach (int o in CodePoints.ToArray(s))
                {
                    if (HKana(o)) continue;
                    if ((flags & 1) != 0 && o == SpaceHalf) continue;
                    if ((flags & 2) != 0 && o == 0xFF65) continue;
                    if ((flags & 4) != 0 && o >= 0xFF61 && o <= 0xFF64) continue;
                    return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsHankakuKana, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>全部がひらがな（ぁ〜ゖ・ゝ・ゞ・ー）。flags 1 空白・2 中黒（・）</summary>
        public static bool IsHiragana(string s, int flags)
        {
            try
            {
                FlagsOk(flags, 3);
                if (s.Length == 0) return false;
                foreach (int o in CodePoints.ToArray(s))
                {
                    if (Hira(o)) continue;
                    if ((flags & 1) != 0 && (o == SpaceFull || o == SpaceHalf)) continue;
                    if ((flags & 2) != 0 && o == 0x30FB) continue;
                    return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsHiragana, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>英数字だけ。width 0 半角・1 全角・2 文字ごとにどちらでも</summary>
        public static bool IsAlnum(string s, int width)
        {
            try
            {
                if (width < 0 || width > 2) throw Fail.Invalid(null, "幅の番号が不正です", ComErrorCodes.BadEnum);
                if (s.Length == 0) return false;
                foreach (int o in CodePoints.ToArray(s)) if (!AlnumCh(o, width, true)) return false;
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsAlnum, new object[] { s, width }))
            {
                throw;
            }
        }

        /// <summary>数字だけ。width は <see cref="IsAlnum"/> と同じ</summary>
        public static bool IsDigits(string s, int width)
        {
            try
            {
                if (width < 0 || width > 2) throw Fail.Invalid(null, "幅の番号が不正です", ComErrorCodes.BadEnum);
                if (s.Length == 0) return false;
                foreach (int o in CodePoints.ToArray(s)) if (!AlnumCh(o, width, false)) return false;
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsDigits, new object[] { s, width }))
            {
                throw;
            }
        }

        /// <summary>機種依存文字（CP932 に直すと 87 区・FA〜FC になる字）の最初の位置。無ければ −1</summary>
        public static long FindPlatformDependent(string s)
        {
            int[] cps = CodePoints.ToArray(s);
            for (int i = 0; i < cps.Length; i++)
            {
                int code = Code(cps[i]);
                if (code >= 0)
                {
                    int lead = code >> 8;
                    if (lead == 0x87 || (lead >= 0xFA && lead <= 0xFC)) return i;
                }
            }
            return -1;
        }

        /// <summary>1 文字の水準。0 1 バイト文字・1 JIS X 0208 の非漢字・2 第 1 水準・3 第 2 水準・4 JIS X 0208 の外の CP932 の字・−1 CP932 に無い。1 文字でなければ !INVALID</summary>
        public static int JisLevel(string ch)
        {
            try
            {
                int[] cps = CodePoints.ToArray(ch);
                if (cps.Length != 1) throw Fail.Invalid(null, "1 文字ではありません", TextCheckErrorCodes.NotOneChar);
                return Level(cps[0]);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindJisLevel, new object[] { ch }))
            {
                throw;
            }
        }

        /// <summary>全部が JIS X 0208 の字。maxLevel 1 は第 1 水準まで・2 は第 2 水準まで（ほかは !INVALID）。singleByte が true なら半角（ASCII・半角カナ）も許す</summary>
        public static bool IsJisX0208(string s, int maxLevel, bool singleByte)
        {
            try
            {
                if (maxLevel != 1 && maxLevel != 2) throw Fail.Invalid(null, "水準が不正です", TextCheckErrorCodes.BadLevel);
                if (s.Length == 0) return false;
                foreach (int c in CodePoints.ToArray(s))
                {
                    int lv = Level(c);
                    if (lv == 0)
                    {
                        if (!singleByte) return false;
                    }
                    else if (lv == 1 || lv == 2) { }
                    else if (lv == 3)
                    {
                        if (maxLevel < 2) return false;
                    }
                    else return false;
                }
                return true;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsJisX0208, new object[] { s, maxLevel, singleByte }))
            {
                throw;
            }
        }

        /// <summary>U+10000 以上の字（UTF-16 でサロゲートペアになる字）の最初の位置。無ければ −1</summary>
        public static long FindNonbmp(string s)
        {
            int[] cps = CodePoints.ToArray(s);
            for (int i = 0; i < cps.Length; i++) if (cps[i] >= 0x10000) return i;
            return -1;
        }

        /// <summary>U+10000 以上の字の数</summary>
        public static long CountNonbmp(string s)
        {
            long n = 0;
            foreach (int c in CodePoints.ToArray(s)) if (c >= 0x10000) n++;
            return n;
        }

        /// <summary>flags の種類の文字の最初の位置。1 制御文字・2 タブ・改行・4 ゼロ幅・向きの制御・BOM・8 私用領域（0〜15）。無ければ −1</summary>
        public static long FindControl(string s, int flags)
        {
            try
            {
                FlagsOk(flags, 15);
                int[] cps = CodePoints.ToArray(s);
                for (int i = 0; i < cps.Length; i++) if (IsCtl(cps[i], flags)) return i;
                return -1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindFindControl, new object[] { s, flags }))
            {
                throw;
            }
        }

        /// <summary>半角数字 3 桁＋4 桁。style 0 <c>123-4567</c>・1 <c>1234567</c>・2 どちらでも。実在は調べない</summary>
        public static bool IsPostalCode(string s, int style)
        {
            try
            {
                return PostalDigits(s, style) != null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsPostalCode, new object[] { s, style }))
            {
                throw;
            }
        }

        /// <summary>どちらの形も受けて、hyphen が true なら <c>123-4567</c>、false なら <c>1234567</c>。形が違えば !INVALID</summary>
        public static string FormatPostalCode(string s, bool hyphen)
        {
            try
            {
                string d = PostalDigits(s, 2);
                if (d == null) throw Fail.Invalid(null, "郵便番号の形ではありません", TextCheckErrorCodes.BadPostalFormat);
                return hyphen ? d.Substring(0, 3) + "-" + d.Substring(3) : d;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindFormatPostalCode, new object[] { s, hyphen }))
            {
                throw;
            }
        }

        /// <summary>実務の簡易なメールアドレスの形（RFC 5322 の全部ではない）。legacy が true のときだけ先頭・末尾のドットと連続ドットを許す</summary>
        public static bool IsEmail(string s, bool legacy)
        {
            int[] cps = CodePoints.ToArray(s);
            int at = -1, ats = 0;
            for (int i = 0; i < cps.Length; i++)
            {
                if (cps[i] == '@')
                {
                    ats++;
                    at = i;
                }
            }
            if (ats != 1 || cps.Length > 254) return false;
            int llen = at, dlen = cps.Length - at - 1;
            if (llen < 1 || llen > 64 || dlen < 1 || dlen > 253) return false;
            for (int i = 0; i < llen; i++)
            {
                if (cps[i] != '.' && !IsAtext(cps[i])) return false;
            }
            if (!legacy)
            {
                if (cps[0] == '.' || cps[llen - 1] == '.') return false;
                for (int i = 0; i + 1 < llen; i++) if (cps[i] == '.' && cps[i + 1] == '.') return false;
            }
            // ドメインをドットで区切ったラベル
            var labels = new List<int[]>();
            int st = at + 1;
            for (int i = at + 1; i <= cps.Length; i++)
            {
                if (i == cps.Length || cps[i] == '.')
                {
                    var lb = new int[i - st];
                    System.Array.Copy(cps, st, lb, 0, lb.Length);
                    labels.Add(lb);
                    st = i + 1;
                }
            }
            if (labels.Count < 2) return false;
            foreach (int[] lb in labels)
            {
                if (lb.Length < 1 || lb.Length > 63 || lb[0] == '-' || lb[lb.Length - 1] == '-') return false;
                foreach (int c in lb) if (!IsLabelCh(c)) return false;
            }
            int[] last = labels[labels.Count - 1];
            foreach (int c in last) if (c < '0' || c > '9') return true;
            return false;
        }

        private static bool Part(int[] cps, int from, int to, int kind)
        {
            if (to <= from) return false;
            for (int i = from; i < to; i++)
            {
                int o = cps[i];
                bool ok = kind == 0 ? ZKana(o) : kind == 1 ? HKana(o) : Hira(o);
                if (!ok) return false;
            }
            return true;
        }

        /// <summary>カナ（ひらがな）の氏名。kind 0 全角カナ・1 半角カナ・2 ひらがな。sep 0 空白 1 つで姓と名を区切る・1 区切りなし・2 どちらでも</summary>
        public static bool IsKanaName(string s, int kind, int sep)
        {
            try
            {
                if (kind < 0 || kind > 2 || sep < 0 || sep > 2) throw Fail.Invalid(null, "種類・区切りの番号が不正です", ComErrorCodes.BadEnum);
                int[] cps = CodePoints.ToArray(s);
                var spaces = new List<int>();
                for (int i = 0; i < cps.Length; i++) if (cps[i] == SpaceHalf || cps[i] == SpaceFull) spaces.Add(i);
                if (spaces.Count == 0) return (sep == 1 || sep == 2) && Part(cps, 0, cps.Length, kind);
                if (spaces.Count != 1 || sep == 1) return false;
                int p = spaces[0];
                return Part(cps, 0, p, kind) && Part(cps, p + 1, cps.Length, kind);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TextCheckErrorCodes.LookKindIsKanaName, new object[] { s, kind, sep }))
            {
                throw;
            }
        }
    }
}
