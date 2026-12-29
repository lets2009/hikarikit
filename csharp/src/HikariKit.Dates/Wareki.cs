using System;
using System.Globalization;
using System.Text;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>和暦の書式。数値は C 版と同じ。</summary>
    public enum WarekiStyle
    {
        /// <summary>令和元年5月1日</summary>
        Kanji = 0,
        /// <summary>令和1年5月1日</summary>
        KanjiNum = 1,
        /// <summary>R1.5.1</summary>
        Alpha = 2,
        /// <summary>R01.05.01</summary>
        AlphaPad = 3
    }

    /// <summary>
    /// 和暦（元号）の変換。対応範囲は 1873-01-01（明治6年＝グレゴリオ暦の採用）から。
    /// 標準の JapaneseCalendar と違い、OS の設定に左右されず、「元年」表記・英字表記・
    /// 全角入力の読み取り・元号の期間外の厳密なエラーに対応する。時刻は無視する。
    /// </summary>
    public static class Wareki
    {
        /// <summary>扱う最初の日</summary>
        public static readonly DateTime MinDate = new DateTime(1873, 1, 1);

        private static readonly string[] ShortKanji = { null, "明", "大", "昭", "平", "令" };

        /// <summary>日付の元号。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        public static Era EraOf(DateTime date)
        {
            date = date.Date;
            if (date < MinDate)
            {
                throw new HikariKitDateException(HikariKitDateErrorKind.Range, "1873-01-01 より前は扱えません", DatesErrorCodes.WarekiOutOfRange);
            }
            for (int e = 5; e >= 2; e--)
            {
                if (date >= ((Era)e).Start())
                {
                    return (Era)e;
                }
            }
            return Era.Meiji;   // MinDate（1873-01-01）以後はどの日付も明治以降
        }

        /// <summary>和暦の年（元年は 1）</summary>
        public static int EraYear(DateTime date)
        {
            return date.Year - EraOf(date).Start().Year + 1;
        }

        /// <summary>元号・和暦年・月・日 → 日付。その元号の期間に無い日付は Invalid</summary>
        public static DateTime ToDate(Era era, int eraYear, int month, int day)
        {
            int startYear = era.Start().Year;
            if (eraYear < 1 || eraYear > 9999 - startYear + 1)
            {
                throw Invalid("和暦の年が不正です", DatesErrorCodes.BadEraYear);
            }
            int y = startYear + eraYear - 1;
            if (month < 1 || month > 12 || day < 1 || day > DateTime.DaysInMonth(y, month))
            {
                throw Invalid("存在しない日付です", ComErrorCodes.NoSuchDate);
            }
            var d = new DateTime(y, month, day);
            if (d < MinDate)
            {
                throw new HikariKitDateException(HikariKitDateErrorKind.Range, "1873-01-01 より前は扱えません", DatesErrorCodes.WarekiOutOfRange);
            }
            if (EraOf(d) != era)
            {
                throw Invalid(era.Kanji() + "の期間外です", DatesErrorCodes.OutsideEra);
            }
            return d;
        }

        /// <summary>和暦の文字列にする</summary>
        public static string Format(DateTime date, WarekiStyle style = WarekiStyle.Kanji)
        {
            try
            {
                Era era = EraOf(date);
                int ey = EraYear(date);
                int m = date.Month;
                int d = date.Day;
                var ci = CultureInfo.InvariantCulture;
                switch (style)
                {
                    case WarekiStyle.Kanji:
                        return era.Kanji() + (ey == 1 ? "元" : ey.ToString(ci)) + "年" + m.ToString(ci) + "月" + d.ToString(ci) + "日";
                    case WarekiStyle.KanjiNum:
                        return era.Kanji() + ey.ToString(ci) + "年" + m.ToString(ci) + "月" + d.ToString(ci) + "日";
                    case WarekiStyle.Alpha:
                        return era.Letter() + ey.ToString(ci) + "." + m.ToString(ci) + "." + d.ToString(ci);
                    case WarekiStyle.AlphaPad:
                        return era.Letter() + ey.ToString("00", ci) + "." + m.ToString("00", ci) + "." + d.ToString("00", ci);
                    default:
                        throw Invalid("書式が不正です: " + (int)style, ComErrorCodes.BadEnum);
                }
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookWarekiFormat, new object[] { date, style }))
            {
                throw;
            }
        }

        /// <summary>和暦の文字列を読む。読めなければ false（元号の期間外・存在しない日付も false）</summary>
        public static bool TryParse(string text, out DateTime result)
        {
            try
            {
                result = Parse(text);
                return true;
            }
            catch (HikariKitDateException)
            {
                result = default(DateTime);
                return false;
            }
        }

        /// <summary>
        /// 和暦の文字列を読む。
        /// 令和元年5月1日 / 令和1年5月1日 / 令和 1 年 5 月 1 日 / R1.5.1 / r01/05/01 / R1-5-1 / 令1.5.1 /
        /// Ｒ１．５．１（全角も可・空白は無視）。
        /// 読めない形は Parse、元号の期間外・存在しない日付は Invalid、範囲外は Range。
        /// </summary>
        public static DateTime Parse(string text)
        {
            try
            {
                if (text == null)
                {
                    throw ParseError(null, DatesErrorCodes.WarekiUnreadable);
                }
                string s = Normalize(text);
                if (System.Text.RegularExpressions.Regex.IsMatch(s, @"\A[1-5][0-9]{6}\z"))
                {
                    // 元号の番号つきの 7 けた（GYYMMDD。5080401 = 令和 8 年 4 月 1 日）は、英字の書き方（R08.04.01）に読み替える
                    s = ((Era)(s[0] - '0')).Letter() + s.Substring(1, 2) + "." + s.Substring(3, 2) + "." + s.Substring(5, 2);
                }
                int pos = 0;
                Era? era = null;

                for (int e = 1; e <= 5 && era == null; e++)
                {
                    if (s.StartsWith(((Era)e).Kanji(), StringComparison.Ordinal))
                    {
                        era = (Era)e;
                        pos = 2;
                    }
                }
                for (int e = 1; e <= 5 && era == null; e++)
                {
                    if (s.StartsWith(ShortKanji[e], StringComparison.Ordinal))
                    {
                        era = (Era)e;
                        pos = 1;
                    }
                }
                if (era == null && s.Length > 0 && s[0] < 0x80)
                {
                    char c = char.ToUpperInvariant(s[0]);
                    for (int e = 1; e <= 5 && era == null; e++)
                    {
                        if (c == ((Era)e).Letter())
                        {
                            era = (Era)e;
                            pos = 1;
                        }
                    }
                }
                if (era == null)
                {
                    throw ParseError(text, DatesErrorCodes.WarekiUnreadable);
                }

                int ey;
                if (pos < s.Length && s[pos] == '元')
                {
                    ey = 1;
                    pos++;
                }
                else
                {
                    ey = ReadNumber(s, ref pos, text);
                }
                int sep1 = ReadSeparator(s, ref pos, '年');
                if (sep1 == 0)
                {
                    throw ParseError(text, DatesErrorCodes.WarekiUnreadable);
                }
                int m = ReadNumber(s, ref pos, text);
                int sep2 = ReadSeparator(s, ref pos, '月');
                if (sep2 == 0 || sep1 != sep2)
                {
                    throw ParseError(text, DatesErrorCodes.WarekiUnreadable);
                }
                int d = ReadNumber(s, ref pos, text);
                if (sep1 == 1 && pos < s.Length && s[pos] == '日')
                {
                    pos++;
                }
                if (pos != s.Length)
                {
                    throw ParseError(text, DatesErrorCodes.WarekiUnreadable);
                }
                return ToDate(era.Value, ey, m, d);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookWarekiParse, new object[] { text }))
            {
                throw;
            }
        }

        /// <summary>全角英数記号→半角、空白を除く</summary>
        private static string Normalize(string text)
        {
            var sb = new StringBuilder(text.Length);
            foreach (char ch in text)
            {
                char c = ch;
                if (c == ' ' || c == '\t' || c == '\r' || c == '\n' || c == '　')
                {
                    continue;
                }
                if (c >= '！' && c <= '～')
                {
                    c = (char)(c - 0xFF01 + 0x21);
                }
                sb.Append(c);
            }
            return sb.ToString();
        }

        private static int ReadNumber(string s, ref int pos, string original)
        {
            int v = 0, n = 0;
            while (pos < s.Length && s[pos] >= '0' && s[pos] <= '9')
            {
                if (n >= 4)
                {
                    throw ParseError(original, DatesErrorCodes.WarekiUnreadable);
                }
                v = v * 10 + (s[pos] - '0');
                pos++;
                n++;
            }
            if (n == 0)
            {
                throw ParseError(original, DatesErrorCodes.WarekiUnreadable);
            }
            return v;
        }

        /// <summary>1=漢字, 2=記号, 0=なし</summary>
        private static int ReadSeparator(string s, ref int pos, char kanji)
        {
            if (pos >= s.Length)
            {
                return 0;
            }
            char c = s[pos];
            if (c == kanji)
            {
                pos++;
                return 1;
            }
            if (c == '.' || c == '/' || c == '-')
            {
                pos++;
                return 2;
            }
            return 0;
        }

        internal static string Iso(DateTime d)
        {
            return d.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
        }

        private static HikariKitDateException ParseError(string text, string errorCode = null)
        {
            return new HikariKitDateException(HikariKitDateErrorKind.Parse, "和暦として読めません", errorCode);
        }

        private static HikariKitDateException Invalid(string message, string errorCode = null)
        {
            return new HikariKitDateException(HikariKitDateErrorKind.Invalid, message, errorCode);
        }
    }
}
