using System;
using System.Collections.Generic;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>休みにする日（組み合わせて使う）。数値は C 版の UF_OFF_* と同じ。</summary>
    [Flags]
    public enum OffDays
    {
        /// <summary>休みなし</summary>
        None = 0,
        /// <summary>土曜</summary>
        Saturday = 0x01,
        /// <summary>日曜</summary>
        Sunday = 0x02,
        /// <summary>祝日・休日</summary>
        Holiday = 0x04,
        /// <summary>12/29〜1/3（官公庁・多くの会社）</summary>
        YearEnd = 0x08,
        /// <summary>12/31〜1/3（銀行）</summary>
        BankYearEnd = 0x10,
        /// <summary>土日祝</summary>
        Standard = Saturday | Sunday | Holiday,
        /// <summary>土日祝＋12/29〜1/3</summary>
        Government = Standard | YearEnd,
        /// <summary>土日祝＋12/31〜1/3</summary>
        Bank = Standard | BankYearEnd
    }

    /// <summary>休みの日を営業日に寄せる方法。数値は C 版と同じ。</summary>
    public enum Adjust
    {
        /// <summary>寄せない</summary>
        None = 0,
        /// <summary>翌営業日</summary>
        Following = 1,
        /// <summary>前営業日</summary>
        Preceding = 2,
        /// <summary>翌営業日。ただし月をまたぐなら前営業日</summary>
        ModifiedFollowing = 3,
        /// <summary>前営業日。ただし月をまたぐなら翌営業日</summary>
        ModifiedPreceding = 4
    }

    /// <summary>
    /// 営業日のカレンダー。変更できない（スレッド安全）。時刻は無視する。
    /// <code>
    /// var cal = BusinessCalendar.Standard;                         // 土日祝休み
    /// var company = BusinessCalendar.Government                    // ＋年末年始
    ///     .WithClosedDays(new[] { new DateTime(2026, 8, 13) });    // ＋会社の休み
    /// DateTime d = cal.AddBusinessDays(new DateTime(2026, 12, 25), 3);
    /// </code>
    /// </summary>
    public sealed class BusinessCalendar
    {
        /// <summary>土日祝休み</summary>
        public static readonly BusinessCalendar Standard = Of(OffDays.Standard);
        /// <summary>土日祝と 12/29〜1/3 が休み</summary>
        public static readonly BusinessCalendar Government = Of(OffDays.Government);
        /// <summary>土日祝と 12/31〜1/3 が休み（銀行）</summary>
        public static readonly BusinessCalendar Bank = Of(OffDays.Bank);

        /// <summary>休みが続きすぎる設定で止まらないための上限</summary>
        private const int MaxConsecutiveOff = 366;

        private readonly HashSet<DateTime> _closedDays;

        private BusinessCalendar(OffDays offDays, HashSet<DateTime> closedDays)
        {
            OffDays = offDays;
            _closedDays = closedDays;
        }

        /// <summary>休みにする日</summary>
        public OffDays OffDays { get; }

        /// <summary>休みの組み合わせから作る</summary>
        public static BusinessCalendar Of(OffDays offDays)
        {
            return new BusinessCalendar(offDays, new HashSet<DateTime>());
        }

        /// <summary>会社独自の休み（創立記念日・夏季休業など）を足したカレンダーを返す</summary>
        public BusinessCalendar WithClosedDays(IEnumerable<DateTime> days)
        {
            if (days == null) throw new ArgumentNullException(nameof(days));
            var s = new HashSet<DateTime>(_closedDays);
            foreach (DateTime d in days)
            {
                s.Add(d.Date);
            }
            return new BusinessCalendar(OffDays, s);
        }

        /// <summary>営業日なら true。祝日を見る設定で範囲外の年は <see cref="HikariKitDateException"/>（Range）</summary>
        public bool IsBusinessDay(DateTime date)
        {
            var lookDate = date;
            try
            {
                date = date.Date;
                DayOfWeek w = date.DayOfWeek;
                int m = date.Month;
                int d = date.Day;
                if ((OffDays & OffDays.Saturday) != 0 && w == DayOfWeek.Saturday) return false;
                if ((OffDays & OffDays.Sunday) != 0 && w == DayOfWeek.Sunday) return false;
                if ((OffDays & OffDays.YearEnd) != 0 && ((m == 12 && d >= 29) || (m == 1 && d <= 3))) return false;
                if ((OffDays & OffDays.BankYearEnd) != 0 && ((m == 12 && d == 31) || (m == 1 && d <= 3))) return false;
                if ((OffDays & OffDays.Holiday) != 0 && Holidays.IsHoliday(date)) return false;
                return !_closedDays.Contains(date);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarIsBusinessDay, new object[] { lookDate }))
            {
                throw;
            }
        }

        private DateTime Step(DateTime d, int step)
        {
            for (int i = 0; i < MaxConsecutiveOff; i++)
            {
                if ((step > 0 && d.Date == DateTime.MaxValue.Date) || (step < 0 && d.Date == DateTime.MinValue.Date))
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Range, "日付が範囲外になりました", DatesErrorCodes.DateOutOfRange);
                }
                d = d.AddDays(step);
                if (IsBusinessDay(d))
                {
                    return d;
                }
            }
            throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "営業日が見つかりません（休みが続きすぎます）", DatesErrorCodes.NoBusinessDay);
        }

        /// <summary>n 営業日後（負なら前）。起点は数えない。n=0 なら起点のまま（Excel の WORKDAY と同じ）</summary>
        public DateTime AddBusinessDays(DateTime date, int n)
        {
            try
            {
                DateTime d = date.Date;
                int step = n >= 0 ? 1 : -1;
                long count = Math.Abs((long)n);
                for (long i = 0; i < count; i++)
                {
                    d = Step(d, step);
                }
                return d;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarAddBusinessDays, new object[] { date, n }))
            {
                throw;
            }
        }

        /// <summary>休みの日を営業日に寄せる。営業日ならそのまま</summary>
        public DateTime AdjustDate(DateTime date, Adjust mode)
        {
            var lookDate = date;
            try
            {
                date = date.Date;
                if (mode < Adjust.None || mode > Adjust.ModifiedPreceding)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "寄せ方が不正です: " + (int)mode, ComErrorCodes.BadEnum);
                }
                if (mode == Adjust.None || IsBusinessDay(date))
                {
                    return date;
                }
                switch (mode)
                {
                    case Adjust.Following:
                        return Step(date, 1);
                    case Adjust.Preceding:
                        return Step(date, -1);
                    case Adjust.ModifiedFollowing:
                    {
                        DateTime f = Step(date, 1);
                        return f.Month == date.Month ? f : Step(date, -1);
                    }
                    default: // ModifiedPreceding
                    {
                        DateTime p = Step(date, -1);
                        return p.Month == date.Month ? p : Step(date, 1);
                    }
                }
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarAdjust, new object[] { lookDate, mode }))
            {
                throw;
            }
        }

        /// <summary>from〜to（両端を含む）の営業日数。from が後なら負（Excel の NETWORKDAYS と同じ）</summary>
        public long CountBusinessDays(DateTime from, DateTime to)
        {
            try
            {
                DateTime a = from.Date, b = to.Date;
                int sign = 1;
                if (a > b)
                {
                    DateTime t = a;
                    a = b;
                    b = t;
                    sign = -1;
                }
                long c = 0;
                for (DateTime d = a; ; d = d.AddDays(1))
                {
                    if (IsBusinessDay(d)) c++;
                    if (d == b) break;
                }
                return c * sign;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarCountBusinessDays, new object[] { from, to }))
            {
                throw;
            }
        }

        /// <summary>締め日・支払日の計算（例: 20日締め翌月10日払い）</summary>
        /// <param name="date">取引日（納品日・請求日など）</param>
        /// <param name="closingDay">締め日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）</param>
        /// <param name="monthsAfter">締めの月から何か月後に払うか（0=当月, 1=翌月, 2=翌々月）</param>
        /// <param name="payDay">支払日。0 か 99 なら月末。1〜31 は日にち（月の日数より大きければ月末）</param>
        /// <param name="mode">支払日が休みのときの寄せ方</param>
        public DateTime PaymentDate(DateTime date, int closingDay, int monthsAfter, int payDay, Adjust mode)
        {
            var lookDate = date;
            try
            {
                date = date.Date;
                if (closingDay < 0 || (closingDay > 31 && closingDay != 99) || payDay < 0 || (payDay > 31 && payDay != 99) || monthsAfter < 0 || monthsAfter > 120)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "締め日・支払日の指定が不正です", DatesErrorCodes.BadPaymentTerms);
                }
                int dim = DateTime.DaysInMonth(date.Year, date.Month);
                int close = (closingDay == 0 || closingDay > dim) ? dim : closingDay;
                int idx = date.Year * 12 + (date.Month - 1) + monthsAfter + (date.Day > close ? 1 : 0);
                int y = idx / 12, m = idx % 12 + 1;
                if (y > 9999)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Range, "日付が範囲外になりました", DatesErrorCodes.DateOutOfRange);
                }
                dim = DateTime.DaysInMonth(y, m);
                int pd = (payDay == 0 || payDay > dim) ? dim : payDay;
                return AdjustDate(new DateTime(y, m, pd), mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarPaymentDate, new object[] { lookDate, closingDay, monthsAfter, payDay, mode }))
            {
                throw;
            }
        }
    
        /// <summary>
        /// その月の n 番目の営業日（n=1 で月初の営業日、n=-1 で月末の営業日）。
        /// n=0 や、その月の営業日の数を超える n は <see cref="HikariKitDateException"/>（Invalid）。
        /// </summary>
        public DateTime NthBusinessDayOfMonth(int year, int month, int n)
        {
            try
            {
                if (n == 0 || month < 1 || month > 12)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "n または月が不正です", DatesErrorCodes.BadNthOrMonth);
                }
                if (year < 1 || year > 9999)
                {
                    throw new HikariKitDateException(HikariKitDateErrorKind.Range, "年は 1〜9999 だけ扱えます", DatesErrorCodes.YearOutOfRange);
                }
                int dim = DateTime.DaysInMonth(year, month);
                int count = 0;
                long target = Math.Abs((long)n);
                for (int i = 1; i <= dim; i++)
                {
                    var d = new DateTime(year, month, n > 0 ? i : dim + 1 - i);
                    if (IsBusinessDay(d) && ++count == target)
                    {
                        return d;
                    }
                }
                throw new HikariKitDateException(HikariKitDateErrorKind.Invalid,
                    year + "年" + month + "月の営業日は " + count + " 日しかありません", DatesErrorCodes.NotEnoughBusinessDays);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesErrorCodes.LookBusinessCalendarNthBusinessDayOfMonth, new object[] { year, month, n }))
            {
                throw;
            }
        }

        /// <summary>その月の最初の営業日</summary>
        public DateTime FirstBusinessDayOfMonth(int year, int month)
        {
            return NthBusinessDayOfMonth(year, month, 1);
        }

        /// <summary>その月の最後の営業日（月末の営業日）</summary>
        public DateTime LastBusinessDayOfMonth(int year, int month)
        {
            return NthBusinessDayOfMonth(year, month, -1);
        }
    }
}
