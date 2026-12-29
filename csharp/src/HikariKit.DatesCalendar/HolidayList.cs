using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesCalendar
{
    /// <summary>祝日の一覧（関数 id <c>dates.holidays.list_year</c> ほか）。1955〜2099 年だけ（外は Range）</summary>
    public static class HolidayList
    {
        private static List<string[]> Rows(long a, long b)
        {
            var rows = new List<string[]>();
            for (long n = a; n <= b; n++)
            {
                string h = DateCore.HolidayName(n);
                if (h != null)
                {
                    rows.Add(new[] { DateCore.FmtDate(n), h });
                    if (rows.Count > DateCore.ListLimit) throw DateCore.RangeError("日付が範囲外です", DatesCalcErrorCodes.ListTooLong);
                }
            }
            return rows;
        }

        /// <summary>その年の祝日の表 [[YYYY-MM-DD, 名前], ...]（振替休日・国民の休日を含む）</summary>
        public static List<string[]> ListYear(int year)
        {
            try
            {
                if (year < DateCore.HolMin || year > DateCore.HolMax) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange);
                return Rows(DateCore.ToOrd(year, 1, 1), DateCore.ToOrd(year, 12, 31));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysListYear, new object[] { year }))
            {
                throw;
            }
        }

        /// <summary>期間（両端を含む）の祝日の表。3,700 行を超えると Range</summary>
        public static List<string[]> ListRange(DateTime fromDate, DateTime toDate)
        {
            try
            {
                int a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                foreach (int n in new[] { a, b })
                {
                    int y = DateCore.FromOrd(n).Year;
                    if (y < DateCore.HolMin || y > DateCore.HolMax) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange);
                }
                return Rows(a, b);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysListRange, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        /// <summary>その日より後の最初の祝日（[YYYY-MM-DD, 名前]）。2099 年を超えるなら Range</summary>
        public static string[] NextHoliday(DateTime date)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                int y = DateCore.FromOrd(n).Year;
                if (y < DateCore.HolMin || y > DateCore.HolMax) throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange);
                long last = DateCore.ToOrd(DateCore.HolMax, 12, 31);
                for (long c = (long)n + 1; c <= last; c++)
                {
                    string h = DateCore.HolidayName(c);
                    if (h != null) return new[] { DateCore.FmtDate(c), h };
                }
                throw DateCore.RangeError("日付が範囲外です", DatesErrorCodes.HolidayYearOutOfRange);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalendarErrorCodes.LookHolidaysNextHoliday, new object[] { date }))
            {
                throw;
            }
        }
    }
}
