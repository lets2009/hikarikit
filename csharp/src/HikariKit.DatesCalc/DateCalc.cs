using System;
using System.Collections.Generic;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesCalc
{
    /// <summary>
    /// 日付の計算：曜日・足し引き・差・月と年・週・年度と四半期・期間・暦の周辺（元号・干支・学年）。
    /// 日付は <see cref="DateTime"/> で受け渡す（時刻は無視）。範囲は 0001-01-01〜9999-12-31（外は Range）。
    /// 列挙の番号（曜日の番号・月末の扱いなど）の誤りは Invalid。エラーは <c>HikariKitDateException</c>。
    /// 関数 id は <c>dates.calc.*</c>・<c>dates.wareki.era_*</c>・<c>dates.ages.school_grade</c>。
    /// </summary>
    public static class DateCalc
    {
        /// <summary>曜日の番号: 1=月 … 7=日</summary>
        public const int WeekdayIso = 0;
        /// <summary>曜日の番号: 0=日 … 6=土</summary>
        public const int WeekdaySun0 = 1;
        /// <summary>曜日の名前: 月</summary>
        public const int NameShort = 0;
        /// <summary>曜日の名前: 月曜日</summary>
        public const int NameLong = 1;
        /// <summary>曜日の名前: Mon</summary>
        public const int NameEn3 = 2;
        /// <summary>曜日の名前: Monday</summary>
        public const int NameEn = 3;
        /// <summary>月末の扱い: 丸める（1/31 + 1 か月 → 2/28）</summary>
        public const int EndClamp = 0;
        /// <summary>月末の扱い: あふれる（1/31 + 1 か月 → 3/3）</summary>
        public const int EndOverflow = 1;
        /// <summary>月末の扱い: 月末を保つ（2/28 + 1 か月 → 3/31）</summary>
        public const int EndKeep = 2;
        /// <summary>2/29 の扱い: 2/28</summary>
        public const int LeapFeb28 = 0;
        /// <summary>2/29 の扱い: 3/1</summary>
        public const int LeapMar1 = 1;
        /// <summary>週の始まり: 月曜</summary>
        public const int WeekMon = 0;
        /// <summary>週の始まり: 日曜</summary>
        public const int WeekSun = 1;

        private const string Stems = "甲乙丙丁戊己庚辛壬癸";
        private const string Branches = "子丑寅卯辰巳午未申酉戌亥";

        // ---------------------------------------------------------------- 内部の計算

        /// <summary>通日に k か月を足す（mode 0 月末に収める・1 あふれた日数を翌月へ・2 月末は月末へ）</summary>
        public static long AddMonthsOrd(long n, long k, int mode)
        {
            if (mode < 0 || mode > 2) throw DateCore.InvalidError("月末の扱いは 0・1・2 です", ComErrorCodes.BadEnum);
            Ymd p = DateCore.FromOrd(n);
            Ymd q = DateCore.YmAdd(p.Year, p.Month, k);
            int dm = DateCore.Dim(q.Year, q.Month);
            if (mode == 1 && p.Day > dm)
                return DateCore.ToOrd(q.Year, q.Month, dm) + (p.Day - dm);   // あふれた日数を翌月へ（9999-12 では起きない）
            if (mode == 2 && p.Day == DateCore.Dim(p.Year, p.Month))
                return DateCore.ToOrd(q.Year, q.Month, dm);
            return DateCore.ToOrd(q.Year, q.Month, Math.Min(p.Day, dm));
        }

        private static long DiffMonthsOrd(long a, long b)
        {
            if (b < a) return -DiffMonthsOrd(b, a);
            Ymd f = DateCore.FromOrd(a);
            Ymd t = DateCore.FromOrd(b);
            long m0 = ((long)t.Year * 12 + t.Month) - ((long)f.Year * 12 + f.Month);
            return AddMonthsOrd(a, m0, 0) <= b ? m0 : m0 - 1;
        }

        /// <summary>週の始まりから何日たっているか（start 0=月曜始まり、1=日曜始まり）</summary>
        private static int WeekOffset(long n, int start)
        {
            if (start == 0) return DateCore.IsoWd(n) - 1;
            if (start == 1) return DateCore.IsoWd(n) % 7;
            throw DateCore.InvalidError("週の始まりは 0（月曜）か 1（日曜）です", ComErrorCodes.BadEnum);
        }

        private static void NeedStart(int sm)
        {
            if (sm < 1 || sm > 12) throw DateCore.InvalidError("年度の始まりの月は 1〜12 です", DatesCalcErrorCodes.BadFiscalStartMonth);
        }

        /// <summary>年度の最初の月から何か月目か（0〜11）</summary>
        private static int FiscalK(int month, int sm)
        {
            return (int)DateCore.FloorMod(month - sm, 12);
        }

        private static EraRow EraByName(string tok)
        {
            foreach (EraRow e in DateCore.EraTable)
            {
                if (tok == e.Name || tok == e.Kanji1) return e;
                if (tok.Length == 1 && tok[0] < 128)
                {
                    char u = tok[0];
                    if (u >= 'a' && u <= 'z') u = (char)(u - 32);
                    if (u >= 'A' && u <= 'Z' && u.ToString() == e.Letter) return e;
                }
            }
            return null;
        }

        // 元号の番号（1 明治〜5 令和）は EraTable の並び順 + 1。

        /// <summary>半角数字 width けたを確かめ、元号の番号と年を返す</summary>
        private static void SplitCode(string text, int width, out int g, out int yy)
        {
            if (text == null || text.Length != width || !DateCore.IsDig(text)) throw DateCore.ParseError("半角数字 " + width + " けたで書いてください", DatesCalcErrorCodes.CodeDigits);
            g = text[0] - '0';
            yy = (text[1] - '0') * 10 + (text[2] - '0');
            if (g < 1 || g > 5 || yy < 1) throw DateCore.InvalidError("元号の番号（1〜5）か年が不正です", DatesCalcErrorCodes.BadEraNumberOrYear);
        }

        private static int NeedRule(int rule)
        {
            if (rule != 0 && rule != 1) throw DateCore.InvalidError("rule は 0（法律どおり）か 1（年度で切り替え）です", ComErrorCodes.BadEnum);
            return rule;
        }

        /// <summary>改元の日 start（通日）以後に始まる最初の年度の年（4 月 1 日ちょうどならその年）</summary>
        private static int FiscalFirstYear(int start)
        {
            Ymd p = DateCore.FromOrd(start);
            return (p.Month * 100 + p.Day) <= 401 ? p.Year : p.Year + 1;
        }

        /// <summary>元号 g の、ルールでの最初の年と最後の年（最後が無ければ int.MaxValue）</summary>
        private static void EraYears(int g, int rule, out int first, out int last)
        {
            EraRow e = DateCore.EraTable[g - 1];
            if (rule == 0)
            {
                first = DateCore.FromOrd(e.Start).Year;
                last = e.End == EraRow.NoEnd ? int.MaxValue : DateCore.FromOrd(e.End).Year;
                return;
            }
            first = FiscalFirstYear(e.Start);
            last = g == DateCore.EraTable.Length ? int.MaxValue : FiscalFirstYear(DateCore.EraTable[g].Start);
        }

        private static int CodeYear(int g, int yy, int rule)
        {
            int first, last;
            EraYears(g, rule, out first, out last);
            int gy = DateCore.FromOrd(DateCore.EraTable[g - 1].Start).Year + yy - 1;
            if (gy < first || gy > last) throw DateCore.InvalidError("その元号にない年です", DatesCalcErrorCodes.NoSuchEraYear);
            if (gy < DateCore.WarekiMinYear || gy > DateCore.WarekiMaxYear) throw DateCore.RangeError("和暦は 1873〜2099 年だけです", DatesErrorCodes.WarekiOutOfRange);
            return gy;
        }

        /// <summary>通日 n の元号の番号（1〜5）。1873-01-01〜2099-12-31 の外は Range</summary>
        private static int EraIndex(int n, int rule)
        {
            DateCore.EraOfOrd(n);                                 // 範囲の確かめ
            if (rule == 1)
            {
                Ymd p = DateCore.FromOrd(n);
                n = (int)DateCore.ToOrd(p.Month >= 4 ? p.Year : p.Year - 1, 4, 1);   // 年度の初日
            }
            int g = 1;
            for (int k = 0; k < DateCore.EraTable.Length; k++)
            {
                if (n >= DateCore.EraTable[k].Start) g = k + 1;
            }
            return g;
        }

        private static void EraIndexYear(int n, int rule, out int g, out int ey)
        {
            g = EraIndex(n, rule);
            ey = DateCore.FromOrd(n).Year - DateCore.FromOrd(DateCore.EraTable[g - 1].Start).Year + 1;
        }

        // ---------------------------------------------------------------- 曜日

        /// <summary>曜日の番号。style 0: ISO（1=月〜7=日）、1: 0=日〜6=土</summary>
        public static int Weekday(DateTime date, int style = 0)
        {
            try
            {
                int w = DateCore.IsoWd(DateCore.OrdOf(date));
                if (style == 0) return w;
                if (style == 1) return w % 7;
                throw DateCore.InvalidError("style は 0 か 1 です", ComErrorCodes.BadEnum);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekday, new object[] { date, style }))
            {
                throw;
            }
        }

        /// <summary>曜日の名前。style 0 「月」・1 「月曜日」・2 「Mon」・3 「Monday」</summary>
        public static string WeekdayName(DateTime date, int style = 0)
        {
            try
            {
                int w = DateCore.IsoWd(DateCore.OrdOf(date)) - 1;
                if (style == 0) return DateCore.WdKanji.Substring(w, 1);
                if (style == 1) return DateCore.WdKanji.Substring(w, 1) + "曜日";
                if (style == 2) return DateCore.WdEn3[w];
                if (style == 3) return DateCore.WdEn[w];
                throw DateCore.InvalidError("style は 0〜3 です", ComErrorCodes.BadEnum);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekdayName, new object[] { date, style }))
            {
                throw;
            }
        }

        /// <summary>土曜か日曜か</summary>
        public static bool IsWeekend(DateTime date)
        {
            try
            {
                return DateCore.IsoWd(DateCore.OrdOf(date)) >= 6;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsWeekend, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>その日より後の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める</summary>
        public static DateTime NextWeekday(DateTime date, int weekday, bool include = false)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                if (weekday < 1 || weekday > 7) throw DateCore.InvalidError("曜日は 1〜7 です", ComErrorCodes.BadEnum);
                long delta = DateCore.FloorMod(weekday - DateCore.IsoWd(n), 7);
                if (delta == 0 && !include) delta = 7;
                return DateCore.DateOf(n + delta);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcNextWeekday, new object[] { date, weekday, include }))
            {
                throw;
            }
        }

        /// <summary>その日より前の最初の ○曜日（weekday は ISO の 1〜7）。include なら当日も含める</summary>
        public static DateTime PrevWeekday(DateTime date, int weekday, bool include = false)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                if (weekday < 1 || weekday > 7) throw DateCore.InvalidError("曜日は 1〜7 です", ComErrorCodes.BadEnum);
                long delta = DateCore.FloorMod(DateCore.IsoWd(n) - weekday, 7);
                if (delta == 0 && !include) delta = 7;
                return DateCore.DateOf(n - delta);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcPrevWeekday, new object[] { date, weekday, include }))
            {
                throw;
            }
        }

        /// <summary>第 n ○曜日。n は 1〜5・-1〜-5（後ろから）。その月に無ければ Invalid</summary>
        public static DateTime NthWeekday(int year, int month, int n, int weekday)
        {
            try
            {
                DateCore.NeedMonth(month);
                if (weekday < 1 || weekday > 7 || n == 0 || n > 5 || n < -5) throw DateCore.InvalidError("n か曜日が範囲外です", DatesCalcErrorCodes.BadNthOrWeekday);
                DateCore.NeedYear(year);
                long first = DateCore.ToOrd(year, month, 1);
                int dm = DateCore.Dim(year, month);
                long day;
                if (n > 0) day = 1 + DateCore.FloorMod(weekday - DateCore.IsoWd(first), 7) + 7 * (n - 1);
                else day = dm - DateCore.FloorMod(DateCore.IsoWd(first + dm - 1) - weekday, 7) - 7 * (-n - 1);
                if (day < 1 || day > dm) throw DateCore.InvalidError("その月に該当の日がありません", DatesCalcErrorCodes.NoSuchWeekdayInMonth);
                return DateCore.DateOf(first + day - 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcNthWeekday, new object[] { year, month, n, weekday }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 足し引き

        /// <summary>n 日後（負なら前）</summary>
        public static DateTime AddDays(DateTime date, int n)
        {
            try
            {
                return DateCore.DateOf(DateCore.OrdOf(date) + (long)n);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddDays, new object[] { date, n }))
            {
                throw;
            }
        }

        /// <summary>n 週間後（負なら前）</summary>
        public static DateTime AddWeeks(DateTime date, int n)
        {
            try
            {
                return DateCore.DateOf(DateCore.OrdOf(date) + 7L * n);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddWeeks, new object[] { date, n }))
            {
                throw;
            }
        }

        /// <summary>n か月後（負なら前）。月末の扱いは endMode（0 丸める・1 あふれる・2 月末を保つ）</summary>
        public static DateTime AddMonths(DateTime date, int n, int endMode = 0)
        {
            try
            {
                return DateCore.DateOf(AddMonthsOrd(DateCore.OrdOf(date), n, endMode));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddMonths, new object[] { date, n, endMode }))
            {
                throw;
            }
        }

        /// <summary>n 年後（負なら前）。2/29 だけ leapMode（0: 2/28、1: 3/1）で扱う</summary>
        public static DateTime AddYears(DateTime date, int n, int leapMode = 0)
        {
            try
            {
                if (leapMode != 0 && leapMode != 1) throw DateCore.InvalidError("leap_mode は 0 か 1 です", ComErrorCodes.BadEnum);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                long y2 = (long)p.Year + n;
                DateCore.NeedYear(y2);
                if (p.Month == 2 && p.Day == 29 && !DateCore.IsLeap(y2))
                    return DateCore.DateOf(leapMode == 0 ? DateCore.ToOrd(y2, 2, 28) : DateCore.ToOrd(y2, 3, 1));
                return DateCore.DateOf(DateCore.ToOrd(y2, p.Month, p.Day));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYears, new object[] { date, n, leapMode }))
            {
                throw;
            }
        }

        /// <summary>年・月・日をまとめて足す（年と月を先に足し、最後に日を足す）</summary>
        public static DateTime AddYmd(DateTime date, int years, int months, int days, int endMode = 0)
        {
            try
            {
                long r = AddMonthsOrd(DateCore.OrdOf(date), (long)years * 12 + months, endMode);
                return DateCore.DateOf(r + days);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYmd, new object[] { date, years, months, days, endMode }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 差

        /// <summary>to − from の日数</summary>
        public static int DiffDays(DateTime fromDate, DateTime toDate)
        {
            try
            {
                return DateCore.OrdOf(toDate) - DateCore.OrdOf(fromDate);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffDays, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        /// <summary>満の週数（0 の方へ切り捨て）</summary>
        public static int DiffWeeks(DateTime fromDate, DateTime toDate)
        {
            try
            {
                return (DateCore.OrdOf(toDate) - DateCore.OrdOf(fromDate)) / 7;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffWeeks, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        /// <summary>満の月数（AddMonths(from, m, 丸める) が to 以下となる最大の m。to が前なら符号を逆にする）</summary>
        public static int DiffMonths(DateTime fromDate, DateTime toDate)
        {
            try
            {
                return (int)DiffMonthsOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffMonths, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        /// <summary>満の年数（0 の方へ切り捨て）</summary>
        public static int DiffYears(DateTime fromDate, DateTime toDate)
        {
            try
            {
                return (int)(DiffMonthsOrd(DateCore.OrdOf(fromDate), DateCore.OrdOf(toDate)) / 12);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYears, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        /// <summary>[年, 月, 日] の 3 要素。to が from より前なら Invalid</summary>
        public static int[] DiffYmd(DateTime fromDate, DateTime toDate)
        {
            try
            {
                int a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                if (b < a) throw DateCore.InvalidError("終了日が開始日より前です", DatesCalcErrorCodes.EndBeforeStart);
                long m = DiffMonthsOrd(a, b);
                long baseOrd = AddMonthsOrd(a, m, 0);
                return new[] { (int)(m / 12), (int)(m % 12), (int)(b - baseOrd) };
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYmd, new object[] { fromDate, toDate }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 月・年

        /// <summary>月の初日</summary>
        public static DateTime FirstOfMonth(DateTime date)
        {
            try
            {
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                return DateCore.DateOf(DateCore.ToOrd(p.Year, p.Month, 1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFirstOfMonth, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>月末日</summary>
        public static DateTime EndOfMonth(DateTime date)
        {
            try
            {
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                return DateCore.DateOf(DateCore.ToOrd(p.Year, p.Month, DateCore.Dim(p.Year, p.Month)));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEndOfMonth, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>月の日数</summary>
        public static int DaysInMonth(int year, int month)
        {
            try
            {
                DateCore.NeedMonth(month);
                DateCore.NeedYear(year);
                return DateCore.Dim(year, month);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDaysInMonth, new object[] { year, month }))
            {
                throw;
            }
        }

        /// <summary>うるう年か</summary>
        public static bool IsLeapYear(int year)
        {
            try
            {
                DateCore.NeedYear(year);
                return DateCore.IsLeap(year);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsLeapYear, new object[] { year }))
            {
                throw;
            }
        }

        /// <summary>年の何日目か（1 月 1 日が 1）</summary>
        public static int DayOfYear(DateTime date)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                Ymd p = DateCore.FromOrd(n);
                return n - (int)DateCore.ToOrd(p.Year, 1, 1) + 1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDayOfYear, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>年月（YYYY-MM）に n か月を足す</summary>
        public static string AddYearMonth(string ym, int n)
        {
            try
            {
                Ymd p = DateCore.ParseYm(ym);
                Ymd q = DateCore.YmAdd(p.Year, p.Month, n);
                return DateCore.FmtYm(q.Year, q.Month);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcAddYearMonth, new object[] { ym, n }))
            {
                throw;
            }
        }

        /// <summary>2 つの年月（YYYY-MM）の月数の差（to − from）</summary>
        public static int DiffYearMonth(string fromYm, string toYm)
        {
            try
            {
                Ymd f = DateCore.ParseYm(fromYm);
                Ymd t = DateCore.ParseYm(toYm);
                return (t.Year * 12 + t.Month) - (f.Year * 12 + f.Month);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcDiffYearMonth, new object[] { fromYm, toYm }))
            {
                throw;
            }
        }

        /// <summary>両端を含む年月（YYYY-MM）の一覧。from が後なら空。3,700 個を超えると Range</summary>
        public static List<string> ListYearMonths(string fromYm, string toYm)
        {
            try
            {
                Ymd f = DateCore.ParseYm(fromYm);
                Ymd t = DateCore.ParseYm(toYm);
                long cnt = ((long)t.Year * 12 + t.Month) - ((long)f.Year * 12 + f.Month) + 1;
                var res = new List<string>();
                if (cnt <= 0) return res;
                if (cnt > DateCore.ListLimit) throw DateCore.RangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.ListTooLong);
                for (int i = 0; i < cnt; i++)
                {
                    Ymd q = DateCore.YmAdd(f.Year, f.Month, i);
                    res.Add(DateCore.FmtYm(q.Year, q.Month));
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcListYearMonths, new object[] { fromYm, toYm }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 週

        /// <summary>その日を含む週の初日（start 0=月曜始まり、1=日曜始まり）</summary>
        public static DateTime WeekStart(DateTime date, int start = 0)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                return DateCore.DateOf(n - WeekOffset(n, start));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekStart, new object[] { date, start }))
            {
                throw;
            }
        }

        /// <summary>その日を含む週の末日</summary>
        public static DateTime WeekEnd(DateTime date, int start = 0)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                return DateCore.DateOf(n - WeekOffset(n, start) + 6);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekEnd, new object[] { date, start }))
            {
                throw;
            }
        }

        /// <summary>ISO 週番号（1〜53）</summary>
        public static int IsoWeek(DateTime date)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                long th = n - DateCore.IsoWd(n) + 4;          // その週の木曜日
                Ymd p = DateCore.FromOrd(th);
                return (int)((th - DateCore.ToOrd(p.Year, 1, 1)) / 7) + 1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsoWeek, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>ISO 週の属する年</summary>
        public static int IsoWeekYear(DateTime date)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                return DateCore.FromOrd(n - DateCore.IsoWd(n) + 4).Year;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcIsoWeekYear, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>1 日を含む週を第 1 週として、何週目か</summary>
        public static int WeekOfMonth(DateTime date, int start = 0)
        {
            try
            {
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                int off = WeekOffset(DateCore.ToOrd(p.Year, p.Month, 1), start);
                return (off + p.Day - 1) / 7 + 1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcWeekOfMonth, new object[] { date, start }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 年度・期

        /// <summary>年度（名前は始まる年。4 月始まりで 2027-03-31 は 2026 年度）</summary>
        public static int FiscalYear(DateTime date, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                return p.Month >= startMonth ? p.Year : p.Year - 1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYear, new object[] { date, startMonth }))
            {
                throw;
            }
        }

        /// <summary>年度の初日</summary>
        public static DateTime FiscalYearStart(int fiscalYear, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                DateCore.NeedYear(fiscalYear);
                return DateCore.DateOf(DateCore.ToOrd(fiscalYear, startMonth, 1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYearStart, new object[] { fiscalYear, startMonth }))
            {
                throw;
            }
        }

        /// <summary>年度の末日</summary>
        public static DateTime FiscalYearEnd(int fiscalYear, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                DateCore.NeedYear(fiscalYear);
                if (startMonth == 1) return DateCore.DateOf(DateCore.ToOrd(fiscalYear, 12, 31));
                DateCore.NeedYear((long)fiscalYear + 1);
                return DateCore.DateOf(DateCore.ToOrd(fiscalYear + 1, startMonth, 1) - 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalYearEnd, new object[] { fiscalYear, startMonth }))
            {
                throw;
            }
        }

        /// <summary>年度の四半期（1〜4）</summary>
        public static int FiscalQuarter(DateTime date, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                return FiscalK(p.Month, startMonth) / 3 + 1;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalQuarter, new object[] { date, startMonth }))
            {
                throw;
            }
        }

        /// <summary>四半期の初日</summary>
        public static DateTime QuarterStart(DateTime date, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                int k = FiscalK(p.Month, startMonth);
                Ymd q = DateCore.YmAdd(p.Year, p.Month, -(k % 3));
                return DateCore.DateOf(DateCore.ToOrd(q.Year, q.Month, 1));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcQuarterStart, new object[] { date, startMonth }))
            {
                throw;
            }
        }

        /// <summary>四半期の末日</summary>
        public static DateTime QuarterEnd(DateTime date, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                int k = FiscalK(p.Month, startMonth);
                Ymd q = DateCore.YmAdd(p.Year, p.Month, 3 - (k % 3));          // 次の四半期の最初の月
                return DateCore.DateOf(DateCore.ToOrd(q.Year, q.Month, 1) - 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcQuarterEnd, new object[] { date, startMonth }))
            {
                throw;
            }
        }

        /// <summary>1 上期・2 下期</summary>
        public static int FiscalHalf(DateTime date, int startMonth = 4)
        {
            try
            {
                NeedStart(startMonth);
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(date));
                return FiscalK(p.Month, startMonth) < 6 ? 1 : 2;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcFiscalHalf, new object[] { date, startMonth }))
            {
                throw;
            }
        }

        // ---------------------------------------------------------------- 期間

        /// <summary>2 つの期間（両端を含む）が重なるか。期間の始めが終わりより後なら Invalid</summary>
        public static bool Overlaps(DateTime aFrom, DateTime aTo, DateTime bFrom, DateTime bTo)
        {
            try
            {
                int af = DateCore.OrdOf(aFrom), at = DateCore.OrdOf(aTo), bf = DateCore.OrdOf(bFrom), bt = DateCore.OrdOf(bTo);
                if (af > at || bf > bt) throw DateCore.InvalidError("期間の始めが終わりより後です", DatesCalcErrorCodes.PeriodReversed);
                return Math.Max(af, bf) <= Math.Min(at, bt);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcOverlaps, new object[] { aFrom, aTo, bFrom, bTo }))
            {
                throw;
            }
        }

        /// <summary>2 つの期間（両端を含む）の重なる日数</summary>
        public static int OverlapDays(DateTime aFrom, DateTime aTo, DateTime bFrom, DateTime bTo)
        {
            try
            {
                int af = DateCore.OrdOf(aFrom), at = DateCore.OrdOf(aTo), bf = DateCore.OrdOf(bFrom), bt = DateCore.OrdOf(bTo);
                if (af > at || bf > bt) throw DateCore.InvalidError("期間の始めが終わりより後です", DatesCalcErrorCodes.PeriodReversed);
                return Math.Max(0, Math.Min(at, bt) - Math.Max(af, bf) + 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcOverlapDays, new object[] { aFrom, aTo, bFrom, bTo }))
            {
                throw;
            }
        }

        /// <summary>期間の日付の一覧（weekdays は 1=月 2=火 4=水 8=木 16=金 32=土 64=日 の足し合わせ）。3,700 個を超えると Range</summary>
        public static List<DateTime> ListDays(DateTime fromDate, DateTime toDate, int weekdays = 127)
        {
            try
            {
                int f = DateCore.OrdOf(fromDate), t = DateCore.OrdOf(toDate);
                if (weekdays < 1 || weekdays > 127) throw DateCore.InvalidError("weekdays は 1〜127 です", DatesCalcErrorCodes.BadWeekdayMask);
                var res = new List<DateTime>();
                for (int n = f; n <= t; n++)
                {
                    if ((weekdays & (1 << (DateCore.IsoWd(n) - 1))) != 0)
                    {
                        res.Add(DateCore.DateOf(n));
                        if (res.Count > DateCore.ListLimit) throw DateCore.RangeError("一覧が 3,700 個を超えます", DatesCalcErrorCodes.ListTooLong);
                    }
                }
                return res;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcListDays, new object[] { fromDate, toDate, weekdays }))
            {
                throw;
            }
        }

        /// <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須）で、0001-01-01〜9999-12-31 の実在する日なら true</summary>
        public static bool IsValidDate(string text)
        {
            if (text == null) return false;
            int ord;
            return DateCore.TryParseIso(text, out ord);
        }

        // ---------------------------------------------------------------- 暦の周辺

        /// <summary>元号（令和 など）。1873-01-01〜2099-12-31 の外は Range</summary>
        public static string EraOf(DateTime date)
        {
            try
            {
                return DateCore.EraOfOrd(DateCore.OrdOf(date)).Name;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiEraOf, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>元号の年（元年は 1）</summary>
        public static int EraYear(DateTime date)
        {
            try
            {
                return DateCore.EraYearOf(DateCore.OrdOf(date));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiEraYear, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>元号の表 [[元号, 略記, 初日, 末日], ...]（末日の無い令和は空文字）</summary>
        public static List<string[]> Eras()
        {
            var res = new List<string[]>();
            foreach (EraRow e in DateCore.EraTable)
                res.Add(new[] { e.Name, e.Letter, DateCore.FmtDate(e.Start), e.End == EraRow.NoEnd ? "" : DateCore.FmtDate(e.End) });
            return res;
        }

        /// <summary>元号（令和・R・令）と年から西暦の年。元号の期間に無い年は Invalid、1873〜2099 年の外は Range</summary>
        public static int ToSeireki(string era, int year)
        {
            try
            {
                EraRow e = EraByName(era);
                if (e == null || year < 1) throw DateCore.InvalidError("元号か年が不正です", DatesCalcErrorCodes.BadEraNameOrYear);
                long gy = (long)DateCore.FromOrd(e.Start).Year + year - 1;
                if (e.End != EraRow.NoEnd && gy > DateCore.FromOrd(e.End).Year) throw DateCore.InvalidError("その元号にない年です", DatesCalcErrorCodes.NoSuchEraYear);
                if (gy < DateCore.WarekiMinYear || gy > DateCore.WarekiMaxYear) throw DateCore.RangeError("和暦は 1873〜2099 年だけです", DatesErrorCodes.WarekiOutOfRange);
                return (int)gy;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiToSeireki, new object[] { era, year }))
            {
                throw;
            }
        }

        /// <summary>元号の切り替わりのルール: 法律どおり（改元の日に切り替える）</summary>
        public const int EraRuleLaw = 0;
        /// <summary>元号の切り替わりのルール: 年度（4 月 1 日始まり）で切り替える。年度の初日の元号を使い、年の数え方はふつうの年のまま</summary>
        public const int EraRuleFiscal = 1;

        /// <summary>
        /// 元号の番号つきの年 <c>GYY</c>（例 <c>"504"</c> = 令和 4 年）から西暦の年。元号の番号は 1 明治・2 大正・3 昭和・4 平成・5 令和。
        /// rule は 0 法律どおり・1 年度で切り替え（1 では平成 32 年がある・令和元年は無い）。半角数字 3 けた以外は Parse、
        /// 番号が 1〜5 の外・年が 00・その元号に無い年・rule が 0/1 以外は Invalid、1873〜2099 年の外は Range
        /// </summary>
        public static int YearFromCode(string text, int rule = 0)
        {
            try
            {
                int g, yy;
                SplitCode(text, 3, out g, out yy);
                return CodeYear(g, yy, NeedRule(rule));
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiYearFromCode, new object[] { text, rule }))
            {
                throw;
            }
        }

        /// <summary>
        /// 元号の番号つきの日付 <c>GYYMMDD</c>（例 <c>"5040401"</c> = 令和 4 年 4 月 1 日）を日付にする。年までは <see cref="YearFromCode"/> と同じ決まり。
        /// 存在しない日や、そのルールでその元号にならない日（rule 0 の <c>"4310501"</c> など）は Invalid
        /// </summary>
        public static DateTime FromCode(string text, int rule = 0)
        {
            try
            {
                int g, yy;
                SplitCode(text, 7, out g, out yy);
                int r = NeedRule(rule);
                int gy = CodeYear(g, yy, r);
                int m = (text[3] - '0') * 10 + (text[4] - '0'), d = (text[5] - '0') * 10 + (text[6] - '0');
                if (m < 1 || m > 12 || d < 1 || d > DateCore.Dim(gy, m)) throw DateCore.InvalidError("存在しない日です", ComErrorCodes.NoSuchDate);
                int n = (int)DateCore.ToOrd(gy, m, d);
                if (EraIndex(n, r) != g) throw DateCore.InvalidError("その元号の期間にない日です", DatesErrorCodes.OutsideEra);
                return DateCore.DateOf(n);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiFromCode, new object[] { text, rule }))
            {
                throw;
            }
        }

        /// <summary>日付を元号の番号つきの 7 けた <c>GYYMMDD</c> にする（例 2022-04-01 → <c>"5040401"</c>）。1873-01-01〜2099-12-31 の外は Range</summary>
        public static string ToCode(DateTime date, int rule = 0)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                DateCore.EraOfOrd(n);                                 // 1873〜2099 年の外は Range（rule より先）
                int r = NeedRule(rule);
                int g, yy;
                EraIndexYear(n, r, out g, out yy);
                Ymd p = DateCore.FromOrd(n);
                return DateCore.Str(g) + DateCore.Pad(yy, 2) + DateCore.Pad(p.Month, 2) + DateCore.Pad(p.Day, 2);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiToCode, new object[] { date, rule }))
            {
                throw;
            }
        }

        /// <summary>元号の番号つきの 7 けた GYYMMDD（例 "5080401" = 令和 8 年 4 月 1 日）を西暦の 8 けた YYYYMMDD（"20260401"）にする。決まりは <see cref="FromCode"/> と同じ</summary>
        public static string CodeToYmd(string text, int rule = 0)
        {
            try
            {
                Ymd p = DateCore.FromOrd(DateCore.OrdOf(FromCode(text, rule)));
                return DateCore.Pad(p.Year, 4) + DateCore.Pad(p.Month, 2) + DateCore.Pad(p.Day, 2);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiCodeToYmd, new object[] { text, rule }))
            {
                throw;
            }
        }

        /// <summary>
        /// 西暦の 8 けた YYYYMMDD（例 "20260401"）を元号の番号つきの 7 けた GYYMMDD（"5080401"）にする。
        /// 半角数字 8 けた以外は Parse、存在しない日は Invalid、1873-01-01〜2099-12-31 の外は Range（rule より先）
        /// </summary>
        public static string YmdToCode(string text, int rule = 0)
        {
            try
            {
                if (text == null || text.Length != 8 || !DateCore.IsDig(text)) throw DateCore.ParseError("半角数字 8 けたで書いてください", DatesCalcErrorCodes.CodeDigits);
                int y = (text[0] - '0') * 1000 + (text[1] - '0') * 100 + (text[2] - '0') * 10 + (text[3] - '0');
                int m = (text[4] - '0') * 10 + (text[5] - '0'), d = (text[6] - '0') * 10 + (text[7] - '0');
                if (y < 1 || m < 1 || m > 12 || d < 1 || d > DateCore.Dim(y, m)) throw DateCore.InvalidError("存在しない日です", ComErrorCodes.NoSuchDate);
                return ToCode(DateCore.DateOf((int)DateCore.ToOrd(y, m, d)), rule);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiYmdToCode, new object[] { text, rule }))
            {
                throw;
            }
        }

        /// <summary>
        /// 元号の切り替わりのルールを選んで和暦の文字列にする。style は <c>Dates.Wareki.Format</c> と同じ
        /// （0 令和元年5月1日・1 令和1年5月1日・2 R1.5.1・3 R01.05.01）。rule 0 は <c>Wareki.Format</c> と同じ答え。
        /// 1 では 2020-01-15 が 平成32年1月15日、令和は 2 年 4 月 1 日から。1873-01-01〜2099-12-31 の外は Range、style・rule の範囲外は Invalid
        /// </summary>
        public static string FormatWithRule(DateTime date, int style, int rule)
        {
            try
            {
                int n = DateCore.OrdOf(date);
                DateCore.EraOfOrd(n);                                 // 1873〜2099 年の外は Range（style・rule より先）
                if (style < 0 || style > 3) throw DateCore.InvalidError("style は 0〜3 です", ComErrorCodes.BadEnum);
                int r = NeedRule(rule);
                int g, ey;
                EraIndexYear(n, r, out g, out ey);
                Ymd p = DateCore.FromOrd(n);
                EraRow e = DateCore.EraTable[g - 1];
                string md = DateCore.Str(p.Month) + "月" + DateCore.Str(p.Day) + "日";
                if (style == 0) return e.Name + (ey == 1 ? "元" : DateCore.Str(ey)) + "年" + md;
                if (style == 1) return e.Name + DateCore.Str(ey) + "年" + md;
                if (style == 2) return e.Letter + DateCore.Str(ey) + "." + DateCore.Str(p.Month) + "." + DateCore.Str(p.Day);
                return e.Letter + DateCore.Pad(ey, 2) + "." + DateCore.Pad(p.Month, 2) + "." + DateCore.Pad(p.Day, 2);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookWarekiFormatWithRule, new object[] { date, style, rule }))
            {
                throw;
            }
        }

        /// <summary>年の干支（十干十二支。年の切り替わりは 1 月 1 日で、立春ではない）</summary>
        public static string EtoOfYear(int year)
        {
            try
            {
                DateCore.NeedYear(year);
                int i = (int)DateCore.FloorMod(year - 4, 60);                      // 4 年が甲子
                return Stems.Substring(i % 10, 1) + Branches.Substring(i % 12, 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEtoOfYear, new object[] { year }))
            {
                throw;
            }
        }

        /// <summary>日の干支（60 日の周期。2000-01-01 は戊午）</summary>
        public static string EtoOfDay(DateTime date)
        {
            try
            {
                long n = DateCore.OrdOf(date);
                int i = (int)((n + 1721425 + 49) % 60);          // 通日 + 1721425 = ユリウス通日。(JDN + 49) mod 60 が 0 なら甲子
                return Stems.Substring(i % 10, 1) + Branches.Substring(i % 12, 1);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookCalcEtoOfDay, new object[] { date }))
            {
                throw;
            }
        }

        /// <summary>基準日の学年。0 未就学・1〜6 小学校・7〜9 中学校・10〜12 高校・13 それより後（学年は 4/1 に上がる）</summary>
        public static int SchoolGrade(DateTime birth, DateTime on)
        {
            try
            {
                int b = DateCore.OrdOf(birth), o = DateCore.OrdOf(on);
                if (o < b) throw DateCore.InvalidError("基準日が生年月日より前です", DatesErrorCodes.BaseBeforeBirth);
                Ymd bp = DateCore.FromOrd(b);
                Ymd op = DateCore.FromOrd(o);
                int schoolYear = op.Month >= 4 ? op.Year : op.Year - 1;
                int entry = (bp.Month * 100 + bp.Day) <= 401 ? bp.Year + 6 : bp.Year + 7;
                int g = schoolYear - entry + 1;
                if (g < 1) return 0;
                return g > 12 ? 13 : g;
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesCalcErrorCodes.LookAgesSchoolGrade, new object[] { birth, on }))
            {
                throw;
            }
        }
    }
}
