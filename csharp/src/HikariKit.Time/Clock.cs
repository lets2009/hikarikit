using System;
using MileageTechno.HikariKit.Bizcore;

namespace MileageTechno.HikariKit.Time
{
    /// <summary>時刻（HH:MM）。00:00〜47:59（25:30 のように翌日にかかる時刻を書ける）。時刻は <c>HH:MM</c> の文字列。</summary>
    public static class Clock
    {
        /// <summary>時刻の上限（47:59 を 0:00 からの分で）</summary>
        public const long ClockMax = 2879;
        private const long AddLimit = 10000000L;

        /// <summary><c>HH:MM</c>（半角・ゼロ埋め・時は 00〜47）→ 0:00 からの分。形の誤り・分が 60 以上は !INVALID、時が 48 以上は !RANGE</summary>
        public static long ClockMinutes(string text)
        {
            if (text.Length != 5 || text[2] != ':' || !TimeText.Digits(text.Substring(0, 2)) || !TimeText.Digits(text.Substring(3)))
                throw Fail.Invalid(null, "HH:MM の形ではありません", TimeErrorCodes.ClockFormat);
            long h = TimeText.Val(text.Substring(0, 2)), m = TimeText.Val(text.Substring(3));
            if (m > 59) throw Fail.Invalid(null, "分は 00〜59 です", TimeErrorCodes.MinuteOver59);
            if (h > 47) throw Fail.Range("時は 00〜47 です", TimeErrorCodes.ClockHourOutOfRange);
            return h * 60 + m;
        }

        /// <summary>0:00 からの分を <c>HH:MM</c> にする（範囲は確かめない）</summary>
        public static string FormatClock(long t)
        {
            return TimeText.Pad(t / 60, 2) + ":" + TimeText.Pad(t % 60, 2);
        }

        /// <summary>
        /// 時刻の書き方（9:05・0905・9時5分・9時半・午後3時30分・25:30。全角数字も読む）を <c>HH:MM</c> にする。
        /// 読めない形は !PARSE、分が 60 以上は !INVALID、時が 48 以上は !RANGE。午前・午後は 0〜11 時。
        /// </summary>
        public static string Parse(string text)
        {
            try
            {
                string s = TimeText.ReadText(text);
                int ampm = -1;
                if (s.StartsWith("午前", StringComparison.Ordinal))
                {
                    ampm = 0;
                    s = s.Substring(2);
                }
                else if (s.StartsWith("午後", StringComparison.Ordinal))
                {
                    ampm = 1;
                    s = s.Substring(2);
                }
                long hh, m;
                string h, mm, rest;
                if (s.IndexOf(':') >= 0)
                {
                    TimeText.Partition(s, ":", out h, out mm);
                    if (!(h.Length >= 1 && h.Length <= 2 && TimeText.Digits(h) && mm.Length == 2 && TimeText.Digits(mm))) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                    hh = TimeText.Val(h);
                    m = TimeText.Val(mm);
                }
                else if (s.IndexOf('時') >= 0)
                {
                    TimeText.Partition(s, "時", out h, out rest);
                    if (!(h.Length >= 1 && h.Length <= 2 && TimeText.Digits(h))) throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                    hh = TimeText.Val(h);
                    if (rest == "") m = 0;
                    else if (rest == "半") m = 30;
                    else if (rest.EndsWith("分", StringComparison.Ordinal) && rest.Length - 1 >= 1 && rest.Length - 1 <= 2
                             && TimeText.Digits(rest.Substring(0, rest.Length - 1)))
                        m = TimeText.Val(rest.Substring(0, rest.Length - 1));
                    else throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                }
                else if (s.Length == 4 && TimeText.Digits(s) && ampm < 0)
                {
                    hh = TimeText.Val(s.Substring(0, 2));
                    m = TimeText.Val(s.Substring(2));
                }
                else throw Fail.Parse("読み取れません", null, TimeErrorCodes.Unreadable);
                if (m > 59) throw Fail.Invalid(null, "分は 00〜59 です", TimeErrorCodes.MinuteOver59);
                if (ampm >= 0)
                {
                    if (hh > 11) throw Fail.Invalid(null, "午前・午後は 0〜11 時です", TimeErrorCodes.BadAmpmHour);
                    hh += 12 * ampm;
                }
                else if (hh > 47) throw Fail.Range("時は 00〜47 です", TimeErrorCodes.ClockHourOutOfRange);
                return FormatClock(hh * 60 + m);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockParse, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>時刻を指定の書き方にする。style: 0 HH:MM・1 H:MM・2 H時M分・3 H時（0 分は省く・30 分は半）・4 午前午後（24 時未満だけ）</summary>
        public static string Format(string time, int style)
        {
            try
            {
                if (style < 0 || style > 4) throw Fail.Invalid(null, "書き方の番号が不正です", ComErrorCodes.BadEnum);
                long t = ClockMinutes(time);
                long h = t / 60, m = t % 60;
                if (style == 0) return TimeText.Pad(h, 2) + ":" + TimeText.Pad(m, 2);
                if (style == 1) return TimeText.S(h) + ":" + TimeText.Pad(m, 2);
                if (style == 2) return TimeText.S(h) + "時" + TimeText.S(m) + "分";
                if (style == 3)
                {
                    if (m == 0) return TimeText.S(h) + "時";
                    if (m == 30) return TimeText.S(h) + "時半";
                    return TimeText.S(h) + "時" + TimeText.S(m) + "分";
                }
                if (h >= 24) throw Fail.Range("午前・午後は 24 時未満だけです", TimeErrorCodes.AmpmNotAllowed);
                return (h < 12 ? "午前" : "午後") + TimeText.S(h % 12) + "時" + TimeText.S(m) + "分";
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockFormat, new object[] { time, style }))
            {
                throw;
            }
        }

        /// <summary>時刻を 0:00 からの分にする（00:00〜47:59）</summary>
        public static long ToMinutes(string time)
        {
            try
            {
                return ClockMinutes(time);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockToMinutes, new object[] { time }))
            {
                throw;
            }
        }

        /// <summary>0:00 からの分（0〜2879）を時刻にする。外は !RANGE</summary>
        public static string FromMinutes(long minutes)
        {
            try
            {
                if (minutes < 0 || minutes > ClockMax) throw Fail.Range("分は 0〜2879 です", TimeErrorCodes.ClockResultOutOfRange);
                return FormatClock(minutes);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockFromMinutes, new object[] { minutes }))
            {
                throw;
            }
        }

        /// <summary>2 つの時刻の間の分。overnight が false で終了が前なら !INVALID、true なら翌日とみなす</summary>
        public static long DiffMinutes(string fromTime, string toTime, bool overnight)
        {
            try
            {
                long x = ClockMinutes(fromTime), y = ClockMinutes(toTime);
                if (y < x)
                {
                    if (!overnight) throw Fail.Invalid(null, "終了が開始より前です", TimeErrorCodes.TimePeriodReversed);
                    return y + 1440 - x;
                }
                return y - x;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockDiffMinutes, new object[] { fromTime, toTime, overnight }))
            {
                throw;
            }
        }

        /// <summary>時刻に分（負も可）を足す。結果が 00:00〜47:59 の外、または分の絶対値が 10,000,000 を超えたら !RANGE</summary>
        public static string AddMinutes(string time, long minutes)
        {
            try
            {
                long t = ClockMinutes(time);
                if (minutes > AddLimit || minutes < -AddLimit) throw Fail.Range("分が大きすぎます", TimeErrorCodes.AddMinutesTooLarge);
                long r = t + minutes;
                if (r < 0 || r > ClockMax) throw Fail.Range("結果が 00:00〜47:59 の外です", TimeErrorCodes.ClockResultOutOfRange);
                return FormatClock(r);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockAddMinutes, new object[] { time, minutes }))
            {
                throw;
            }
        }

        /// <summary>2 つの時間帯の重なる分。開始が終了より後なら !INVALID</summary>
        public static long OverlapMinutes(string aFrom, string aTo, string bFrom, string bTo)
        {
            try
            {
                long x1 = ClockMinutes(aFrom), x2 = ClockMinutes(aTo), y1 = ClockMinutes(bFrom), y2 = ClockMinutes(bTo);
                if (x1 > x2 || y1 > y2) throw Fail.Invalid(null, "開始が終了より後です", TimeErrorCodes.TimePeriodReversed);
                return Math.Max(0, Math.Min(x2, y2) - Math.Max(x1, y1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, TimeErrorCodes.LookClockOverlapMinutes, new object[] { aFrom, aTo, bFrom, bTo }))
            {
                throw;
            }
        }
    }
}
