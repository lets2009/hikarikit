using System;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>
    /// 日本の祝日・休日。対応範囲 1955-01-01〜2099-12-31。
    /// 1955 年から内閣府の公表済みの年までは内閣府「国民の祝日」CSV と全日照合済み。
    /// それより先は現行法と春分・秋分の近似式による予測。
    /// 名称は内閣府の表と同じ（振替休日・国民の休日は「休日」）。時刻は無視する。
    /// </summary>
    public static class Holidays
    {
        /// <summary>扱う最初の年</summary>
        public const int MinYear = 1955;
        /// <summary>扱う最後の年</summary>
        public const int MaxYear = 2099;

        private static readonly DateTime FurikaeStart = new DateTime(1973, 4, 12);
        private static readonly DateTime KokuminStart = new DateTime(1985, 12, 27);
        private static readonly DateTime Law2007 = new DateTime(2007, 1, 1);

        /// <summary>祝日・休日の名称。祝日でなければ null。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        public static string NameOf(DateTime date)
        {
            var lookDate = date;
            try
            {
                date = date.Date;
                if (date.Year < MinYear || date.Year > MaxYear)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Range,
                        "祝日は " + MinYear + "〜" + MaxYear + " 年だけ扱えます", DatesErrorCodes.HolidayYearOutOfRange);
                }
                string name = National(date);
                if (name != null)
                {
                    return name;
                }
                // 振替休日（2007 年以降）: 日曜の祝日のあと、最初の「祝日でない日」
                if (date > Law2007)
                {
                    for (DateTime k = date.AddDays(-1); National(k) != null; k = k.AddDays(-1))
                    {
                        if (k.DayOfWeek == DayOfWeek.Sunday && k >= Law2007)
                        {
                            return "休日";
                        }
                    }
                }
                // 振替休日（2006 年まで）: 日曜の祝日の翌日
                DateTime prev = date.AddDays(-1);
                if (prev >= FurikaeStart && prev < Law2007 && prev.DayOfWeek == DayOfWeek.Sunday && National(prev) != null)
                {
                    return "休日";
                }
                // 国民の休日: 前日と翌日がともに祝日
                if (date >= KokuminStart && National(prev) != null && National(date.AddDays(1)) != null)
                {
                    if (date >= Law2007 || date.DayOfWeek != DayOfWeek.Sunday)
                    {
                        return "休日";
                    }
                }
                return null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookHolidaysNameOf, new object[] { lookDate }))
            {
                throw;
            }
        }

        /// <summary>祝日・休日なら true。範囲外は <see cref="HikariKitDateException"/>（Range）</summary>
        public static bool IsHoliday(DateTime date)
        {
            try
            {
                return NameOf(date) != null;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookHolidaysIsHoliday, new object[] { date }))
            {
                throw;
            }
        }

        private static int NthMonday(int y, int m, int n)
        {
            int w1 = (int)new DateTime(y, m, 1).DayOfWeek; // 0=日 1=月
            int first = 1 + (8 - w1) % 7;
            return first + (n - 1) * 7;
        }

        /// <summary>春分日（1900〜2099 年の近似式。(y-1983)/4 は 0 方向への切り捨て）</summary>
        internal static int VernalEquinox(int y)
        {
            if (y <= 1979)
            {
                return (int)(20.8357 + 0.242194 * (y - 1980) - (y - 1983) / 4);
            }
            return (int)(20.8431 + 0.242194 * (y - 1980) - (y - 1980) / 4);
        }

        /// <summary>秋分日</summary>
        internal static int AutumnalEquinox(int y)
        {
            if (y <= 1979)
            {
                return (int)(23.2588 + 0.242194 * (y - 1980) - (y - 1983) / 4);
            }
            return (int)(23.2488 + 0.242194 * (y - 1980) - (y - 1980) / 4);
        }

        /// <summary>国民の祝日（振替休日・国民の休日を除く）。範囲外の年は null</summary>
        private static string National(DateTime date)
        {
            int y = date.Year;
            if (y < MinYear || y > MaxYear)
            {
                return null;
            }
            int d = date.Day;
            switch (date.Month)
            {
                case 1:
                    if (d == 1) return "元日";
                    if (y <= 1999 ? d == 15 : d == NthMonday(y, 1, 2)) return "成人の日";
                    break;
                case 2:
                    if (d == 11 && y >= 1967) return "建国記念の日";
                    if (d == 23 && y >= 2020) return "天皇誕生日";
                    if (y == 1989 && d == 24) return "大喪の礼";
                    break;
                case 3:
                    if (d == VernalEquinox(y)) return "春分の日";
                    break;
                case 4:
                    if (d == 29) return y <= 1988 ? "天皇誕生日" : (y <= 2006 ? "みどりの日" : "昭和の日");
                    if (y == 1959 && d == 10) return "結婚の儀";
                    break;
                case 5:
                    if (d == 3) return "憲法記念日";
                    if (d == 4 && y >= 2007) return "みどりの日";
                    if (d == 5) return "こどもの日";
                    if (y == 2019 && d == 1) return "休日（祝日扱い）";
                    break;
                case 6:
                    if (y == 1993 && d == 9) return "結婚の儀";
                    break;
                case 7:
                    if (y == 2020) return d == 23 ? "海の日" : d == 24 ? "スポーツの日" : null;
                    if (y == 2021) return d == 22 ? "海の日" : d == 23 ? "スポーツの日" : null;
                    if (y >= 1996 && y <= 2002 && d == 20) return "海の日";
                    if (y >= 2003 && d == NthMonday(y, 7, 3)) return "海の日";
                    break;
                case 8:
                    if (y == 2020) return d == 10 ? "山の日" : null;
                    if (y == 2021) return d == 8 ? "山の日" : null;
                    if (y >= 2016 && d == 11) return "山の日";
                    break;
                case 9:
                    if (d == AutumnalEquinox(y)) return "秋分の日";
                    if (y >= 1966 && y <= 2002 && d == 15) return "敬老の日";
                    if (y >= 2003 && d == NthMonday(y, 9, 3)) return "敬老の日";
                    break;
                case 10:
                    if (y == 2020 || y == 2021) break; // 五輪の年は 7 月へ移動
                    if (y >= 1966 && y <= 1999 && d == 10) return "体育の日";
                    if (y >= 2000 && d == NthMonday(y, 10, 2))
                    {
                        return y <= 2018 ? "体育の日" : y == 2019 ? "体育の日（スポーツの日）" : "スポーツの日";
                    }
                    if (y == 2019 && d == 22) return "休日（祝日扱い）";
                    break;
                case 11:
                    if (d == 3) return "文化の日";
                    if (d == 23) return "勤労感謝の日";
                    if (y == 1990 && d == 12) return "即位礼正殿の儀";
                    break;
                default:          // 12 月
                    if (d == 23 && y >= 1989 && y <= 2018) return "天皇誕生日";
                    break;
            }
            return null;
        }
    }
}
