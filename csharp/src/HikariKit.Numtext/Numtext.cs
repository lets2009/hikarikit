using System;
using System.Collections.Generic;
using System.Numerics;
using System.Text;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Numtext
{
    /// <summary>numtext の共通の部品（内部）</summary>
    internal static class NumCore
    {
        public static readonly BigInteger AmountLimit = Num.Pow10(15);
        public static readonly BigInteger FixedLimit = Num.Pow10(18);
        public const int TextMax = 100;
        public const int RunIntMax = 18;
        public const int RunFracAmount = 6;
        public const int RunFracFixed = 18;
        private const string NegMarks = "-▲△";
        private const string Signs = "-+▲△";

        public static void CheckMode(int mode)
        {
            if (mode < 0 || mode > 3) throw Fail.Invalid(null, "端数処理の番号が不正です", ComErrorCodes.BadEnum);
        }

        public static void CheckEnum(int v, int n)
        {
            if (v < 0 || v >= n) throw Fail.Invalid(null, "番号が不正です", ComErrorCodes.BadEnum);
        }

        private static string ToHalf(string s)
        {
            return Tables.FullwidthAsciiToHalf(s).Replace("−", "-").Replace("￥", "¥");
        }

        private static readonly char[] SpaceChars = { ' ', '　' };

        /// <summary>符号・かっこ・通貨記号・円 を取り除いて本体と負かを返す</summary>
        public static string StripWrappers(string text, out bool neg)
        {
            if (CodePoints.Length(text) > TextMax) throw Fail.Parse("文字列が長すぎます", null, NumtextErrorCodes.TextTooLong);
            string t = ToHalf(text).Trim(SpaceChars);
            var signs = new List<char>();
            if (t.Length >= 2 && t[0] == '(' && t[t.Length - 1] == ')')
            {
                signs.Add('(');
                t = t.Substring(1, t.Length - 2).Trim(SpaceChars);
            }
            if (t.Length > 0 && Signs.IndexOf(t[0]) >= 0)
            {
                signs.Add(t[0]);
                t = t.Substring(1).TrimStart(SpaceChars);
            }
            bool cur = false;
            if (t.Length > 0 && t[0] == '¥')
            {
                cur = true;
                t = t.Substring(1).TrimStart(SpaceChars);
            }
            if (t.Length > 0 && Signs.IndexOf(t[0]) >= 0)
            {
                signs.Add(t[0]);
                t = t.Substring(1).TrimStart(SpaceChars);
            }
            if (t.Length > 0 && t[t.Length - 1] == '円')
            {
                if (cur) throw Fail.Parse("¥ と 円 が両方あります", null, NumtextErrorCodes.CurrencyMarkConflict);
                t = t.Substring(0, t.Length - 1).TrimEnd(SpaceChars);
            }
            if (signs.Count > 1) throw Fail.Parse("符号が 2 つあります", null, NumtextErrorCodes.TooManySigns);
            neg = signs.Count > 0 && (signs[0] == '(' || NegMarks.IndexOf(signs[0]) >= 0);
            return t;
        }

        private static bool IsDigit(char c)
        {
            return c >= '0' && c <= '9';
        }

        /// <summary>数字の並び（3 桁区切り・小数点あり）を pos から読む。読めたら終わりの位置、読めなければ -1</summary>
        public static int MatchNum(string s, int pos)
        {
            int i = pos;
            while (i < s.Length && IsDigit(s[i])) i++;
            int run = i - pos;
            if (run == 0) return -1;
            int end = i;
            if (run <= 3)
            {
                int j = i;
                bool any = false;
                while (j + 3 < s.Length && s[j] == ',' && IsDigit(s[j + 1]) && IsDigit(s[j + 2]) && IsDigit(s[j + 3]))
                {
                    j += 4;
                    any = true;
                }
                if (any) end = j;
            }
            if (end < s.Length && s[end] == '.')
            {
                int k = end + 1;
                while (k < s.Length && IsDigit(s[k])) k++;
                if (k > end + 1) end = k;
            }
            return end;
        }

        /// <summary>数字の並びの値（整数部と小数部をつなげた整数）と小数部の桁数。桁数の上限超過は flag に記録</summary>
        public static BigInteger NumValue(string text, int fracMax, ref bool flag, out int f)
        {
            string s = text.Replace(",", "");
            int dot = s.IndexOf('.');
            string ip = dot < 0 ? s : s.Substring(0, dot);
            string fp = dot < 0 ? "" : s.Substring(dot + 1);
            if (ip.Length > RunIntMax || fp.Length > fracMax)
            {
                flag = true;
                f = 0;
                return BigInteger.Zero;
            }
            f = fp.Length;
            return BigInteger.Parse(ip + fp, System.Globalization.CultureInfo.InvariantCulture);
        }

        public static string Comma(BigInteger v)
        {
            // 呼ぶ側が 0 以上だけを渡す（符号は呼ぶ側で付ける）
            string s = v.ToString(System.Globalization.CultureInfo.InvariantCulture);
            var sb = new StringBuilder();
            for (int i = 0; i < s.Length; i++)
            {
                if (i > 0 && (s.Length - i) % 3 == 0) sb.Append(',');
                sb.Append(s[i]);
            }
            return sb.ToString();
        }
    }

    /// <summary>数字のゆれを読む（全角・桁区切り・円・¥・▲△・かっこ・万 億 兆 千 百 十）</summary>
    public static class Parse
    {
        /// <summary>数字のゆれを読んで固定小数（整数。小数点以下 scale 桁）にする。読めなければ !PARSE、scale が 0〜9 の外は !INVALID、10^18 以上・桁数超過は !RANGE</summary>
        public static long Fixed(string text, int scale, int rounding)
        {
            try
            {
                NumCore.CheckMode(rounding);
                if (scale < 0 || scale > 9) throw Fail.Invalid(null, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits);
                bool neg;
                string body = NumCore.StripWrappers(text, out neg);
                int end = NumCore.MatchNum(body, 0);
                if (end != body.Length) throw Fail.Parse("数字として読めません", null, NumtextErrorCodes.NotANumber);
                bool flag = false;
                int f;
                BigInteger u = NumCore.NumValue(body, NumCore.RunFracFixed, ref flag, out f);
                if (flag) throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits);
                BigInteger v = Num.RoundDiv(u * Num.Pow10(scale), Num.Pow10(f), rounding);
                if (v >= NumCore.FixedLimit) throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                return (long)(neg ? BigInteger.Negate(v) : v);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookParseFixed, new object[] { text, scale, rounding }))
            {
                throw;
            }
        }

        private static int SmallOrder(char c)
        {
            switch (c)
            {
                case '千': return 3;
                case '百': return 2;
                case '十': return 1;
            }
            return -1;
        }

        private static int BigOrder(char c)
        {
            switch (c)
            {
                case '兆': return 3;
                case '億': return 2;
                case '万': return 1;
            }
            return -1;
        }

        /// <summary>数字のゆれ（全角・,・円・¥・▲△・(1,234)・1.2万・3億5千万 など）を読んで金額（円）にする。読めなければ !PARSE。10^15 以上・桁数超過は !RANGE</summary>
        public static long Amount(string text, int rounding)
        {
            try
            {
                NumCore.CheckMode(rounding);
                bool neg;
                string body = NumCore.StripWrappers(text, out neg);
                if (body.Length == 0) throw Fail.Parse("数字がありません", null, NumtextErrorCodes.NotANumber);
                bool flag = false;
                BigInteger k = Num.Pow10(NumCore.RunFracAmount);
                int pos = 0, n = body.Length;
                int lastBig = 4;
                BigInteger total = BigInteger.Zero;
                while (true)
                {
                    BigInteger sec = BigInteger.Zero;
                    int lastSmall = 4;
                    bool anyTerm = false;
                    while (true)
                    {
                        bool hasNum = false;
                        BigInteger num = BigInteger.Zero;
                        int e = NumCore.MatchNum(body, pos);
                        if (e >= 0)
                        {
                            int f;
                            BigInteger u = NumCore.NumValue(body.Substring(pos, e - pos), NumCore.RunFracAmount, ref flag, out f);
                            num = u * Num.Pow10(NumCore.RunFracAmount - f);
                            hasNum = true;
                            pos = e;
                        }
                        int o = pos < n ? SmallOrder(body[pos]) : -1;
                        if (o >= 0)
                        {
                            if (o >= lastSmall) throw Fail.Parse("単位の順序が不正です", null, NumtextErrorCodes.BadUnitOrder);
                            sec += (hasNum ? num : k) * Num.Pow10(o);
                            lastSmall = o;
                            pos++;
                            anyTerm = true;
                            continue;
                        }
                        if (hasNum)
                        {
                            sec += num;
                            anyTerm = true;
                        }
                        break;
                    }
                    if (!anyTerm) throw Fail.Parse("数字がありません", null, NumtextErrorCodes.NotANumber);
                    int bo = pos < n ? BigOrder(body[pos]) : -1;
                    if (bo >= 0)
                    {
                        if (bo >= lastBig) throw Fail.Parse("単位の順序が不正です", null, NumtextErrorCodes.BadUnitOrder);
                        total += sec * Num.Pow10(4 * bo);
                        lastBig = bo;
                        pos++;
                        if (pos == n) break;
                        continue;
                    }
                    total += sec;
                    if (pos != n) throw Fail.Parse("読めない文字があります", null, NumtextErrorCodes.NotANumber);
                    break;
                }
                if (flag) throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits);
                BigInteger v = Num.RoundDiv(total, k, rounding);
                if (v >= NumCore.AmountLimit) throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                return (long)(neg ? BigInteger.Negate(v) : v);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookParseAmount, new object[] { text, rounding }))
            {
                throw;
            }
        }
    }

    /// <summary>漢数字・大字</summary>
    public static class Kanji
    {
        private const int KanjiMax = 60;
        private const string Digits = "〇一二三四五六七八九";

        private static int Digit(char c)
        {
            int i = Digits.IndexOf(c);
            if (i >= 0) return i;
            switch (c)
            {
                case '壱': return 1;
                case '弐': return 2;
                case '参': return 3;
            }
            return -1;
        }

        private static int SmallOrder(char c)
        {
            switch (c)
            {
                case '十':
                case '拾': return 1;
                case '百': return 2;
                case '千': return 3;
            }
            return -1;
        }

        private static int BigOrder(char c)
        {
            switch (c)
            {
                case '万': return 1;
                case '億': return 2;
                case '兆': return 3;
            }
            return -1;
        }

        /// <summary>漢数字・大字（一万二千・壱万弐千・金壱万円也・二〇二六）を数にする。読めなければ !PARSE（60 文字まで）。位取りの書き方は 16 桁を超えると !RANGE</summary>
        public static long Parse(string text)
        {
            try
            {
                if (CodePoints.Length(text) > KanjiMax) throw Fail.Parse("文字列が長すぎます", null, NumtextErrorCodes.TextTooLong);
                string t = text;
                if (t.StartsWith("金", StringComparison.Ordinal)) t = t.Substring(1);
                if (t.EndsWith("円也", StringComparison.Ordinal)) t = t.Substring(0, t.Length - 2);
                else if (t.EndsWith("円", StringComparison.Ordinal)) t = t.Substring(0, t.Length - 1);
                if (t.Length == 0) throw Fail.Parse("数字がありません", null, NumtextErrorCodes.NotANumber);
                if (t == "零") return 0;
                bool allDigits = true;
                foreach (char c in t) if (Digit(c) < 0) allDigits = false;
                if (allDigits)
                {
                    if (t.Length > 16) throw Fail.Range("桁数が多すぎます", NumtextErrorCodes.TooManyDigits);
                    long v = 0;
                    foreach (char c in t) v = v * 10 + Digit(c);
                    return v;
                }
                int pos = 0, n = t.Length;
                int lastBig = 4;
                BigInteger total = BigInteger.Zero;
                while (true)
                {
                    BigInteger sec = BigInteger.Zero;
                    int lastSmall = 4;
                    bool anyTerm = false;
                    while (true)
                    {
                        int d = -1;
                        if (pos < n && Digit(t[pos]) >= 0 && t[pos] != '〇')
                        {
                            d = Digit(t[pos]);
                            pos++;
                        }
                        int o = pos < n ? SmallOrder(t[pos]) : -1;
                        if (o >= 0)
                        {
                            if (o >= lastSmall) throw Fail.Parse("単位の順序が不正です", null, NumtextErrorCodes.BadUnitOrder);
                            sec += (d < 0 ? 1 : d) * Num.Pow10(o);
                            lastSmall = o;
                            pos++;
                            anyTerm = true;
                            continue;
                        }
                        if (d >= 0)
                        {
                            sec += d;
                            anyTerm = true;
                        }
                        break;
                    }
                    if (!anyTerm) throw Fail.Parse("数字がありません", null, NumtextErrorCodes.NotANumber);
                    int bo = pos < n ? BigOrder(t[pos]) : -1;
                    if (bo >= 0)
                    {
                        if (bo >= lastBig) throw Fail.Parse("単位の順序が不正です", null, NumtextErrorCodes.BadUnitOrder);
                        total += sec * Num.Pow10(4 * bo);
                        lastBig = bo;
                        pos++;
                        if (pos == n) break;
                        continue;
                    }
                    total += sec;
                    if (pos != n) throw Fail.Parse("読めない文字があります", null, NumtextErrorCodes.NotANumber);
                    break;
                }
                return (long)total;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookKanjiParse, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>数を位取りの漢数字（2026 → 二〇二六）にする。0 以上 1 京未満。外は !RANGE</summary>
        public static string ToPositional(long number)
        {
            try
            {
                Num.CheckLongArg(number);
                if (number < 0 || number >= 10000000000000000L) throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                string s = Num.Str(number);
                var sb = new StringBuilder();
                foreach (char c in s) sb.Append(Digits[c - '0']);
                return sb.ToString();
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookKanjiToPositional, new object[] { number }))
            {
                throw;
            }
        }
    }

    /// <summary>固定小数・負の金額・万億の形・単位の書き出しと換算</summary>
    public static class Format
    {
        private static readonly long[] UnitFactor = { 1, 1000, 10000, 1000000, 10000000, 100000000 };

        /// <summary>固定小数（整数・小数点以下 scale 桁）を小数の文字列にする。scale は 0〜18（外は !INVALID）。withComma なら整数部を 3 桁区切り</summary>
        public static string Fixed(long value, int scale, bool withComma)
        {
            try
            {
                Num.CheckLongArg(value);
                if (scale < 0 || scale > 18) throw Fail.Invalid(null, "小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.ScaleOutOfRange);
                bool neg = value < 0;
                string s = BigInteger.Abs(new BigInteger(value)).ToString(System.Globalization.CultureInfo.InvariantCulture).PadLeft(scale + 1, '0');
                string ip = scale > 0 ? s.Substring(0, s.Length - scale) : s;
                string fp = scale > 0 ? s.Substring(s.Length - scale) : "";
                if (withComma) ip = NumCore.Comma(BigInteger.Parse(ip, System.Globalization.CultureInfo.InvariantCulture));
                return (neg ? "-" : "") + ip + (scale > 0 ? "." + fp : "");
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatFixed, new object[] { value, scale, withComma }))
            {
                throw;
            }
        }

        /// <summary>負の金額の書き方（3 桁区切りつき）。style: 0 -1,234・1 ▲1,234・2 △1,234・3 (1,234)。0 以上は符号なし</summary>
        public static string Negative(long amount, int style)
        {
            try
            {
                NumCore.CheckEnum(style, 4);
                Num.CheckLongArg(amount);
                string s = NumCore.Comma(BigInteger.Abs(new BigInteger(amount)));
                if (amount >= 0) return s;
                switch (style)
                {
                    case 0: return "-" + s;
                    case 1: return "▲" + s;
                    case 2: return "△" + s;
                }
                return "(" + s + ")";
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatNegative, new object[] { amount, style }))
            {
                throw;
            }
        }

        /// <summary>3億5,000万 の形にする。style: 0 そのまま・1 末尾に 円。絶対値が 1 京未満（外は !RANGE）</summary>
        public static string ManOku(long amount, int style)
        {
            try
            {
                NumCore.CheckEnum(style, 2);
                Num.CheckLongArg(amount);
                long a = Math.Abs(amount);
                if (a >= 10000000000000000L) throw Fail.Range("範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                long[] vals = { a / 1000000000000L, a / 100000000L % 10000, a / 10000L % 10000, a % 10000 };
                string[] units = { "兆", "億", "万", "" };
                var sb = new StringBuilder();
                for (int i = 0; i < 4; i++)
                {
                    if (vals[i] != 0) sb.Append(NumCore.Comma(new BigInteger(vals[i]))).Append(units[i]);
                }
                string s = sb.Length == 0 ? "0" : sb.ToString();
                if (style == 1) s += "円";
                return (amount < 0 ? "-" : "") + s;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatManOku, new object[] { amount, style }))
            {
                throw;
            }
        }

        /// <summary>金額（円）を千円・万円などの単位にする（結果は小数点以下 scale 桁の固定小数）。unit: 0 円・1 千円・2 万円・3 百万円・4 千万円・5 億円</summary>
        public static long ToUnit(long amount, int unit, int scale, int rounding)
        {
            try
            {
                NumCore.CheckEnum(unit, 6);
                NumCore.CheckMode(rounding);
                Num.CheckLongArg(amount);
                if (scale < 0 || scale > 9) throw Fail.Invalid(null, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits);
                if (BigInteger.Abs(amount) >= NumCore.AmountLimit) throw Fail.Range("金額が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                BigInteger v = Num.RoundDiv(new BigInteger(amount) * Num.Pow10(scale), UnitFactor[unit], rounding);
                if (BigInteger.Abs(v) >= NumCore.FixedLimit) throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                return (long)v;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatToUnit, new object[] { amount, unit, scale, rounding }))
            {
                throw;
            }
        }

        /// <summary>単位つきの固定小数（value・小数点以下 scale 桁）を円にする。ToUnit の逆</summary>
        public static long FromUnit(long value, int scale, int unit, int rounding)
        {
            try
            {
                NumCore.CheckEnum(unit, 6);
                NumCore.CheckMode(rounding);
                Num.CheckLongArg(value);
                if (scale < 0 || scale > 9) throw Fail.Invalid(null, "小数点以下の桁数が 0〜9 の外です", BizcoreErrorCodes.BadDigits);
                if (BigInteger.Abs(value) >= NumCore.FixedLimit) throw Fail.Range("値が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                BigInteger v = Num.RoundDiv(new BigInteger(value) * UnitFactor[unit], Num.Pow10(scale), rounding);
                if (BigInteger.Abs(v) >= NumCore.AmountLimit) throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                return (long)v;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFormatFromUnit, new object[] { value, scale, unit, rounding }))
            {
                throw;
            }
        }
    }

    /// <summary>固定小数</summary>
    public static class Fixed
    {
        /// <summary>固定小数の桁数を変える。桁を減らすときだけ端数処理。|value|・結果が 10^18 以上は !RANGE</summary>
        public static long Rescale(long value, int fromScale, int toScale, int rounding)
        {
            try
            {
                NumCore.CheckMode(rounding);
                Num.CheckLongArg(value);
                if (fromScale < 0 || fromScale > 18 || toScale < 0 || toScale > 18) throw Fail.Invalid(null, "小数点以下の桁数が 0〜18 の外です", NumtextErrorCodes.ScaleOutOfRange);
                if (BigInteger.Abs(value) >= NumCore.FixedLimit) throw Fail.Range("値が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                BigInteger v;
                if (toScale >= fromScale) v = new BigInteger(value) * Num.Pow10(toScale - fromScale);
                else v = Num.RoundDiv(value, Num.Pow10(fromScale - toScale), rounding);
                if (BigInteger.Abs(v) >= NumCore.FixedLimit) throw Fail.Range("結果が範囲の外です", NumtextErrorCodes.ValueOutOfRange);
                return (long)v;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, NumtextErrorCodes.LookFixedRescale, new object[] { value, fromScale, toScale, rounding }))
            {
                throw;
            }
        }
    }
}
