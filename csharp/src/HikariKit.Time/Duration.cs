using System;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Time
{
    /// <summary>時間（長さ）の読み書きと換算。時間は分の整数（0〜5,999,999 分＝99999 時間 59 分）。</summary>
    public static class Duration
    {
        /// <summary>時間の上限（99999 時間 59 分）</summary>
        public const long DurMax = 5999999;
        private const long SecMax = (DurMax + 1) * 60 - 1;

        private static long DurationMinutes(string text)
        {
            string s = TimeText.ReadText(text);
            string h, mm, hp, rest, ip, fp;
            if (s.IndexOf(':') >= 0)
            {
                TimeText.Partition(s, ":", out h, out mm);
                if (!(h.Length >= 1 && h.Length <= 5 && TimeText.Digits(h) && mm.Length == 2 && TimeText.Digits(mm))) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                if (TimeText.Val(mm) > 59) throw Fail.Invalid(null, "分は 00〜59 です", TimeErrorCodes.MinuteOver59);
                return TimeText.Val(h) * 60 + TimeText.Val(mm);
            }
            if (s.IndexOf("時間", StringComparison.Ordinal) >= 0)
            {
                TimeText.Partition(s, "時間", out hp, out rest);
                if (hp.IndexOf('.') >= 0)
                {
                    TimeText.Partition(hp, ".", out ip, out fp);
                    if (rest != "" || !TimeText.Digits(ip) || ip.Length > 5 || !TimeText.Digits(fp)) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                    if (fp.Length > 4) throw Fail.Invalid(null, "小数点以下は 4 桁までです", BizcoreErrorCodes.TooManyDecimals);
                    long d = (long)Num.Pow10(fp.Length);
                    long num = (TimeText.Val(ip) * d + TimeText.Val(fp)) * 60;
                    if (num % d != 0) throw Fail.Invalid(null, "分で割り切れません（丸めるなら from_decimal）", TimeErrorCodes.NotWholeMinute);
                    return num / d;
                }
                if (!(TimeText.Digits(hp) && hp.Length <= 5)) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                long hv = TimeText.Val(hp);
                if (rest == "") return hv * 60;
                if (rest == "半") return hv * 60 + 30;
                if (rest.EndsWith("分", StringComparison.Ordinal) && rest.Length - 1 >= 1 && rest.Length - 1 <= 2
                    && TimeText.Digits(rest.Substring(0, rest.Length - 1)))
                {
                    long m = TimeText.Val(rest.Substring(0, rest.Length - 1));
                    if (m > 59) throw Fail.Invalid(null, "分は 0〜59 です", TimeErrorCodes.MinuteOver59);
                    return hv * 60 + m;
                }
                throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
            }
            if (s.EndsWith("分", StringComparison.Ordinal) && s.Length - 1 >= 1 && s.Length - 1 <= 7
                && TimeText.Digits(s.Substring(0, s.Length - 1)))
            {
                long v = TimeText.Val(s.Substring(0, s.Length - 1));
                if (v > DurMax) throw Fail.Range("時間が大きすぎます", TimeErrorCodes.DurationOutOfRange);
                return v;
            }
            throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
        }

        /// <summary>
        /// 時間の書き方（7:30・7時間30分・7時間半・7.75時間・450分。全角数字も読む）を分にする。
        /// 読めない形は !PARSE、小数が分で割り切れないものは !INVALID、99999 時間 59 分の外は !RANGE。
        /// </summary>
        public static long Parse(string text)
        {
            try
            {
                return DurationMinutes(text);       // 99999 時間 59 分を超える形は DurationMinutes の中で !RANGE
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationParse, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>分を時間の書き方にする。style: 0 H:MM・1 HH:MM・2 H時間M分・3 0 の位を省く。0〜5,999,999 分</summary>
        public static string Format(long minutes, int style)
        {
            try
            {
                if (style < 0 || style > 3) throw Fail.Invalid(null, "書き方の番号が不正です", ComErrorCodes.BadEnum);
                if (minutes < 0 || minutes > DurMax) throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange);
                long h = minutes / 60, m = minutes % 60;
                if (style == 0) return TimeText.S(h) + ":" + TimeText.Pad(m, 2);
                if (style == 1) return TimeText.Pad(h, 2) + ":" + TimeText.Pad(m, 2);
                if (style == 2) return TimeText.S(h) + "時間" + TimeText.S(m) + "分";
                if (h == 0) return TimeText.S(m) + "分";
                return m == 0 ? TimeText.S(h) + "時間" : TimeText.S(h) + "時間" + TimeText.S(m) + "分";
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationFormat, new object[] { minutes, style }))
            {
                throw;
            }
        }

        /// <summary>分を小数の時間にする（例: 465 分 → <c>7.75</c>）。digits は小数点以下の桁数（0〜4）、mode は端数処理（0〜3）</summary>
        public static string ToDecimal(long minutes, int digits, int mode)
        {
            try
            {
                Num.CheckRoundMode(mode);
                if (digits < 0 || digits > 4) throw Fail.Invalid(null, "桁数は 0〜4 です", TimeErrorCodes.BadDecimalDigits);
                if (minutes < 0 || minutes > DurMax) throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange);
                long d = (long)Num.Pow10(digits);
                long v = (long)Num.RoundDiv(new BigInteger(minutes) * d, 60, mode);
                if (digits == 0) return TimeText.S(v);
                return TimeText.S(v / d) + "." + TimeText.Pad(v % d, digits);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationToDecimal, new object[] { minutes, digits, mode }))
            {
                throw;
            }
        }

        /// <summary>小数の時間（<c>7.75</c>。全角数字も読む）を分にする。小数点以下は 4 桁まで</summary>
        public static long FromDecimal(string text, int mode)
        {
            try
            {
                Num.CheckRoundMode(mode);
                string s = TimeText.ReadText(text);
                string ip, fp;
                bool dot = TimeText.Partition(s, ".", out ip, out fp);
                if (!TimeText.Digits(ip) || (dot && !TimeText.Digits(fp))) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                if (fp.Length > 4) throw Fail.Invalid(null, "小数点以下は 4 桁までです", BizcoreErrorCodes.TooManyDecimals);
                if (ip.Length > 5) throw Fail.Range("時間が大きすぎます", TimeErrorCodes.DurationOutOfRange);
                long d = (long)Num.Pow10(fp.Length);
                long n = (TimeText.Val(ip) * d + (dot ? TimeText.Val(fp) : 0)) * 60;
                return (long)Num.RoundDiv(n, d, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationFromDecimal, new object[] { text, mode }))
            {
                throw;
            }
        }

        /// <summary><c>H:MM:SS</c> を秒にする（全角数字も読む）。読めない形は !PARSE、分・秒が 60 以上は !INVALID</summary>
        public static long HmsToSeconds(string text)
        {
            try
            {
                string s = TimeText.ReadText(text);
                string[] parts = s.Split(':');
                if (parts.Length != 3) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                string h = parts[0], m = parts[1], sec = parts[2];
                if (!(h.Length >= 1 && h.Length <= 5 && TimeText.Digits(h) && m.Length == 2 && TimeText.Digits(m) && sec.Length == 2 && TimeText.Digits(sec)))
                    throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                if (TimeText.Val(m) > 59 || TimeText.Val(sec) > 59) throw Fail.Invalid(null, "分・秒は 00〜59 です", TimeErrorCodes.MinuteOver59);
                return TimeText.Val(h) * 3600 + TimeText.Val(m) * 60 + TimeText.Val(sec);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationHmsToSeconds, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>秒を <c>H:MM:SS</c> にする。0〜359,999,999 秒の外は !RANGE</summary>
        public static string SecondsToHms(long seconds)
        {
            try
            {
                if (seconds < 0 || seconds > SecMax) throw Fail.Range("秒は 0〜359999999 です", TimeErrorCodes.DurationOutOfRange);
                return TimeText.S(seconds / 3600) + ":" + TimeText.Pad(seconds / 60 % 60, 2) + ":" + TimeText.Pad(seconds % 60, 2);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationSecondsToHms, new object[] { seconds }))
            {
                throw;
            }
        }

        /// <summary>分を unit 分（1〜1440）の単位に丸める（例: 62 分を 15 分単位で切り上げ → 75）</summary>
        public static long RoundMinutes(long minutes, int unit, int mode)
        {
            try
            {
                Num.CheckRoundMode(mode);
                if (unit < 1 || unit > 1440) throw Fail.Invalid(null, "単位は 1〜1440 分です", TimeErrorCodes.BadRoundUnit);
                if (minutes < 0 || minutes > DurMax) throw Fail.Range("分は 0〜5999999 です", TimeErrorCodes.DurationOutOfRange);
                return (long)Num.RoundDiv(minutes, unit, mode) * unit;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookDurationRoundMinutes, new object[] { minutes, unit, mode }))
            {
                throw;
            }
        }
    }
}
