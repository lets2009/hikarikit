using System;
using System.Numerics;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesCalendar;

namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>日割りの計算。金額は円の整数、期間は同じ月の中の 2 日（両端を含む）。端数処理 mode: 0 切り捨て・1 四捨五入・2 切り上げ・3 銀行型。</summary>
    public static class Prorate
    {
        private const long AmountMax = 1000000000000L;

        private static void Args(long amount, long a, long b, out int y, out int m, out int da, out int db)
        {
            if (amount < 0) throw Fail.Invalid(null, "金額が負です", DatesTermsErrorCodes.NegativeAmount);
            if (amount > AmountMax) throw Fail.Range("金額は 10^12 までです", DatesTermsErrorCodes.AmountTooLarge);
            if (a > b) throw Fail.Invalid(null, "開始が終了より後です", DatesCalcErrorCodes.EndBeforeStart);
            Ymd pa = DateCore.FromOrd(a), pb = DateCore.FromOrd(b);
            if (pa.Year != pb.Year || pa.Month != pb.Month) throw Fail.Invalid(null, "開始と終了は同じ月です", DatesTermsErrorCodes.NotSameMonth);
            y = pa.Year;
            m = pa.Month;
            da = pa.Day;
            db = pb.Day;
        }

        /// <summary>月額 amount を from〜to の日数で日割りする。basis: 0 その月の日数で割る・1 30 日で割る（30 日を超えない）。月の初日から末日までなら amount そのまま</summary>
        public static long ProrateAmount(long amount, DateTime fromDate, DateTime toDate, int basis, int mode)
        {
            try
            {
                TermsUtil.NeedEnum(basis, 0, 1);
                TermsUtil.NeedEnum(mode, 0, 1, 2, 3);
                long a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                int y, m, da, db;
                Args(amount, a, b, out y, out m, out da, out db);
                int dm = DateCore.Dim(y, m);
                if (da == 1 && db == dm) return amount;
                long days = b - a + 1;
                if (basis == 0) return (long)Num.RoundDiv(new BigInteger(amount) * days, dm, mode);
                return (long)Num.RoundDiv(new BigInteger(amount) * Math.Min(days, 30), 30, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsProrate, new object[] { amount, fromDate, toDate, basis, mode }))
            {
                throw;
            }
        }

        /// <summary>月額 amount を営業日の数で日割りする（その月の営業日のうち from〜to にある日数 ÷ その月の営業日数）</summary>
        public static long ProrateBusiness(long amount, DateTime fromDate, DateTime toDate, string calendar, int mode)
        {
            try
            {
                TermsUtil.NeedEnum(mode, 0, 1, 2, 3);
                long a = DateCore.OrdOf(fromDate), b = DateCore.OrdOf(toDate);
                int y, m, da, db;
                Args(amount, a, b, out y, out m, out da, out db);
                CompanyCalendar.Cal cal = CompanyCalendar.ParseCalendar(calendar);
                long first = DateCore.ToOrd(y, m, 1);
                long last = DateCore.ToOrd(y, m, DateCore.Dim(y, m));
                long den = 0;
                for (long n = first; n <= last; n++)
                {
                    if (CompanyCalendar.IsBd(cal, n)) den++;
                }
                if (den == 0) throw Fail.Invalid(null, "その月に営業日がありません", DatesTermsErrorCodes.NoBusinessDayInMonth);
                long num = 0;
                for (long n = a; n <= b; n++)
                {
                    if (CompanyCalendar.IsBd(cal, n)) num++;
                }
                return (long)Num.RoundDiv(new BigInteger(amount) * num, den, mode);
            }
            catch (Exception lookEx) when (ErrorLook.Add(lookEx, DatesTermsErrorCodes.LookTermsProrateBusiness, new object[] { amount, fromDate, toDate, calendar, mode }))
            {
                throw;
            }
        }
    }
}
