using System;
using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;
using MileageTechno.HikariKit.DatesCalendar;

namespace MileageTechno.HikariKit.DatesTerms
{
    /// <summary>締め・支払い・契約の内部の部品（日付は 0001-01-01 を 1 とする通日で計算する）</summary>
    internal static class TermsUtil
    {
        /// <summary>一覧の要素の上限</summary>
        public const int ListLimit = 3700;
        /// <summary>月の一覧の上限（100 年）</summary>
        public const int MonthLimit = 1200;
        /// <summary>更新の回数の上限</summary>
        public const int RenewLimit = 10000;
        /// <summary>期間の上限（月）</summary>
        public const long TermMonthsMax = 12000;
        /// <summary>期間の上限（日）</summary>
        public const long TermDaysMax = 3660000;
        /// <summary>サイトの上限（日）</summary>
        public const long SiteDaysMax = 3650;
        /// <summary>サイトの上限（月）</summary>
        public const long SiteMonthsMax = 120;

        /// <summary>全角英数を半角にして、空白を全部取る</summary>
        public static string Squash(string text)
        {
            string s = Tables.FullwidthAsciiToHalf(text);
            var sb = new System.Text.StringBuilder();
            foreach (char c in s)
            {
                if (c != ' ' && c != '\t' && c != '\r' && c != '\n') sb.Append(c);
            }
            return sb.ToString();
        }

        /// <summary>s の i から ASCII の数字を読む。数字が無い・maxlen 桁を超えるときは !PARSE。次の位置を next に返す</summary>
        public static long DigitsAt(string s, int i, int maxlen, out int next)
        {
            int j = i;
            while (j < s.Length && s[j] >= '0' && s[j] <= '9') j++;
            if (j == i || j - i > maxlen) throw Fail.Parse("読み取れません", null, DatesTermsErrorCodes.Unreadable);
            long v = 0;
            for (int k = i; k < j; k++) v = v * 10 + (s[k] - '0');
            next = j;
            return v;
        }

        /// <summary>s の i から w で始まるか</summary>
        public static bool StartsAt(string s, int i, string w)
        {
            return i >= 0 && i + w.Length <= s.Length && string.CompareOrdinal(s, i, w, 0, w.Length) == 0;
        }

        /// <summary>y 年 m 月の締め日（c=0 や月の日数以上は月末）の通日</summary>
        public static long CloseOf(long y, int m, long c)
        {
            int dm = DateCore.Dim(y, m);
            return DateCore.ToOrd(y, m, (c == 0 || c >= dm) ? dm : (int)c);
        }

        /// <summary>n 日を含む締めの期間の締め日（通日）</summary>
        public static long ClosingOrd(long n, long c)
        {
            Ymd p = DateCore.FromOrd(n);
            long e = CloseOf(p.Year, p.Month, c);
            if (n <= e) return e;
            Ymd q = DateCore.YmAdd(p.Year, p.Month, 1);
            return CloseOf(q.Year, q.Month, c);
        }

        /// <summary>列挙の番号の確かめ（範囲の検査より先に行う）</summary>
        public static void NeedEnum(long value, params int[] allowed)
        {
            foreach (int a in allowed)
            {
                if (value == a) return;
            }
            throw Fail.Invalid(null, "番号が不正です", ComErrorCodes.BadEnum);
        }

        private static bool SameMonth(long a, long b)
        {
            Ymd p = DateCore.FromOrd(a), q = DateCore.FromOrd(b);
            return p.Year == q.Year && p.Month == q.Month;
        }

        /// <summary>休みの日の寄せ方（0 そのまま・1 翌営業日・2 前営業日・3 翌営業日（月をまたぐなら前）・4 前営業日（月をまたぐなら翌））</summary>
        public static long AdjustDay(CompanyCalendar.Cal cal, long n, long mode)
        {
            if (mode == 0 || CompanyCalendar.IsBd(cal, n)) return n;
            if (mode == 1) return CompanyCalendar.Step(cal, n, 1);
            if (mode == 2) return CompanyCalendar.Step(cal, n, -1);
            if (mode == 3)
            {
                long f = CompanyCalendar.Step(cal, n, 1);
                return SameMonth(f, n) ? f : CompanyCalendar.Step(cal, n, -1);
            }
            long p = CompanyCalendar.Step(cal, n, -1);
            return SameMonth(p, n) ? p : CompanyCalendar.Step(cal, n, 1);
        }
    }
}
