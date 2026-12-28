using System;
using System.Collections.Generic;
using System.Globalization;
using MileageTechno.HikariKit.Dates;

namespace MileageTechno.HikariKit.DatesCalc
{
    /// <summary>年・月・日の 3 つ組（<see cref="DateCore.FromOrd"/> などの戻り値）</summary>
    public struct Ymd
    {
        /// <summary>年</summary>
        public readonly int Year;
        /// <summary>月</summary>
        public readonly int Month;
        /// <summary>日</summary>
        public readonly int Day;

        /// <summary>作る</summary>
        public Ymd(int year, int month, int day)
        {
            Year = year;
            Month = month;
            Day = day;
        }
    }

    /// <summary>元号の 1 行（名前・英字 1 字・漢字 1 字・初日と末日の通日。令和の末日は <see cref="NoEnd"/>）</summary>
    public sealed class EraRow
    {
        /// <summary>末日が無いことを表す値</summary>
        public const int NoEnd = -1;

        /// <summary>元号の名前（令和 など）</summary>
        public readonly string Name;
        /// <summary>英字 1 字（R など）</summary>
        public readonly string Letter;
        /// <summary>漢字 1 字（令 など）</summary>
        public readonly string Kanji1;
        /// <summary>初日の通日</summary>
        public readonly int Start;
        /// <summary>末日の通日（無ければ <see cref="NoEnd"/>）</summary>
        public readonly int End;

        /// <summary>作る</summary>
        public EraRow(string name, string letter, string kanji1, int start, int end)
        {
            Name = name;
            Letter = letter;
            Kanji1 = kanji1;
            Start = start;
            End = end;
        }
    }

    /// <summary>
    /// 日付の拡充（日付の計算・読み書き・会社のカレンダー・旧暦）の共通の部品。内部用で、利用者は直接使わない。
    /// 日付は 0001-01-01 を 1 とする通日の整数で計算する（先発グレゴリオ暦。浮動小数点・言語の日付ライブラリには頼らない）。
    /// 公開の関数は <see cref="DateTime"/> で受け渡し、境目（<see cref="OrdOf"/>・<see cref="DateOf"/>）だけで通日と変換する。
    /// </summary>
    public static class DateCore
    {
        /// <summary>一覧の要素・営業日を探す日数の上限</summary>
        public const int ListLimit = 3700;
        /// <summary>祝日の最初の年</summary>
        public const int HolMin = 1955;
        /// <summary>祝日の最後の年</summary>
        public const int HolMax = 2099;
        /// <summary>和暦の最初の年</summary>
        public const int WarekiMinYear = 1873;
        /// <summary>和暦の最後の年</summary>
        public const int WarekiMaxYear = 2099;
        /// <summary>0001-01-01 の通日</summary>
        public const int MinOrd = 1;
        /// <summary>9999-12-31 の通日</summary>
        public const int MaxOrd = 3652059;

        private static readonly int[] Cum = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 };

        /// <summary>曜日の漢字（月〜日）</summary>
        public const string WdKanji = "月火水木金土日";
        /// <summary>曜日の英語 3 文字（Mon〜Sun）</summary>
        public static readonly string[] WdEn3 = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" };
        /// <summary>曜日の英語（Monday〜Sunday）</summary>
        public static readonly string[] WdEn = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" };

        /// <summary>元号の表（明治〜令和）</summary>
        public static readonly EraRow[] EraTable =
        {
            new EraRow("明治", "M", "明", (int)ToOrd(1868, 1, 25), (int)ToOrd(1912, 7, 29)),
            new EraRow("大正", "T", "大", (int)ToOrd(1912, 7, 30), (int)ToOrd(1926, 12, 24)),
            new EraRow("昭和", "S", "昭", (int)ToOrd(1926, 12, 25), (int)ToOrd(1989, 1, 7)),
            new EraRow("平成", "H", "平", (int)ToOrd(1989, 1, 8), (int)ToOrd(2019, 4, 30)),
            new EraRow("令和", "R", "令", (int)ToOrd(2019, 5, 1), EraRow.NoEnd),
        };

        /// <summary>和暦の最初の日の通日（1873-01-01）</summary>
        public static readonly int WarekiMinOrd = (int)ToOrd(WarekiMinYear, 1, 1);
        /// <summary>和暦の最後の日の通日（2099-12-31）</summary>
        public static readonly int WarekiMaxOrd = (int)ToOrd(WarekiMaxYear, 12, 31);

        // ---------------------------------------------------------------- 整数の割り算（負の数は小さい方へ丸める）

        /// <summary>切り下げの商（割る数は正）</summary>
        public static long FloorDiv(long a, long b)
        {
            long q = a / b;
            if (a % b != 0 && ((a < 0) != (b < 0))) q--;
            return q;
        }

        /// <summary>切り下げの余り（割る数は正。結果は 0 以上）</summary>
        public static long FloorMod(long a, long b)
        {
            long r = a % b;
            if (r != 0 && ((r < 0) != (b < 0))) r += b;
            return r;
        }

        // ---------------------------------------------------------------- エラー

        /// <summary>範囲外のエラー</summary>
        public static HikariKitDateException RangeError(string message = "日付が範囲外です", string errorCode = DatesErrorCodes.DateOutOfRange)
        {
            return new HikariKitDateException(HikariKitDateErrorKind.Range, message, errorCode);
        }

        /// <summary>不正な値のエラー</summary>
        public static HikariKitDateException InvalidError(string message = "不正な値です", string errorCode = null)
        {
            return new HikariKitDateException(HikariKitDateErrorKind.Invalid, message, errorCode);
        }

        /// <summary>読み取れないエラー</summary>
        public static HikariKitDateException ParseError(string message = "読み取れません", string errorCode = null)
        {
            return new HikariKitDateException(HikariKitDateErrorKind.Parse, message, errorCode);
        }

        // ---------------------------------------------------------------- 暦の計算

        /// <summary>うるう年か</summary>
        public static bool IsLeap(long y)
        {
            return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
        }

        /// <summary>月の日数</summary>
        public static int Dim(long y, int m)
        {
            if (m == 2) return IsLeap(y) ? 29 : 28;
            return (m == 4 || m == 6 || m == 9 || m == 11) ? 30 : 31;
        }

        /// <summary>年月日 → 通日（0001-01-01 = 1）</summary>
        public static long ToOrd(long y, int m, int d)
        {
            long y1 = y - 1;
            return y1 * 365 + FloorDiv(y1, 4) - FloorDiv(y1, 100) + FloorDiv(y1, 400) + Cum[m - 1]
                + (m > 2 && IsLeap(y) ? 1 : 0) + d;
        }

        /// <summary>通日 → 年月日（通日は 1 以上）</summary>
        public static Ymd FromOrd(long n)
        {
            long n0 = n - 1;
            long q400 = n0 / 146097;
            long r = n0 % 146097;
            long q100 = Math.Min(r / 36524, 3);
            r -= q100 * 36524;
            long q4 = r / 1461;
            r %= 1461;
            long q1 = Math.Min(r / 365, 3);
            r -= q1 * 365;
            int y = (int)(q400 * 400 + q100 * 100 + q4 * 4 + q1 + 1);
            int m = 1;
            while (r >= Dim(y, m))
            {
                r -= Dim(y, m);
                m++;
            }
            return new Ymd(y, m, (int)r + 1);
        }

        /// <summary>ISO の曜日（1=月 … 7=日）。通日 1（0001-01-01）は月曜</summary>
        public static int IsoWd(long n)
        {
            return (int)FloorMod(n - 1, 7) + 1;
        }

        /// <summary>通日が 0001-01-01〜9999-12-31 の中か確かめる（外なら Range）</summary>
        public static int Chk(long n)
        {
            if (n < MinOrd || n > MaxOrd) throw RangeError();
            return (int)n;
        }

        /// <summary><see cref="DateTime"/>（時刻は捨てる）→ 通日</summary>
        public static int OrdOf(DateTime date)
        {
            return (int)(date.Date.Ticks / TimeSpan.TicksPerDay) + 1;
        }

        /// <summary>通日 → <see cref="DateTime"/>（範囲外は Range）</summary>
        public static DateTime DateOf(long n)
        {
            Chk(n);
            return new DateTime((n - 1) * TimeSpan.TicksPerDay);
        }

        /// <summary>通日 → <c>YYYY-MM-DD</c></summary>
        public static string FmtDate(long n)
        {
            Ymd p = FromOrd(n);
            return Pad(p.Year, 4) + "-" + Pad(p.Month, 2) + "-" + Pad(p.Day, 2);
        }

        /// <summary>0 埋めの整数</summary>
        public static string Pad(long v, int width)
        {
            return v.ToString("D" + width.ToString(CultureInfo.InvariantCulture), CultureInfo.InvariantCulture);
        }

        /// <summary>整数を文字にする（地域設定に左右されない）</summary>
        public static string Str(long v)
        {
            return v.ToString(CultureInfo.InvariantCulture);
        }

        /// <summary>半角の数字だけの空でない文字列か（他の文字種の数字は通さない）</summary>
        public static bool IsDig(string s)
        {
            if (s.Length == 0) return false;
            for (int i = 0; i < s.Length; i++)
            {
                if (s[i] < '0' || s[i] > '9') return false;
            }
            return true;
        }

        /// <summary>半角の数字だけの文字列の値（長い桁は 10 の 15 乗で頭打ち）</summary>
        public static long DigVal(string s)
        {
            long v = 0;
            for (int i = 0; i < s.Length; i++)
            {
                v = v * 10 + (s[i] - '0');
                if (v > 1000000000000000L) v = 1000000000000000L;
            }
            return v;
        }

        /// <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須・半角）→ 通日。形が違えば false。存在しない日・0000 年も false</summary>
        public static bool TryParseIso(string s, out int ord)
        {
            ord = 0;
            if (s.Length != 10 || s[4] != '-' || s[7] != '-') return false;
            string ys = s.Substring(0, 4), ms = s.Substring(5, 2), ds = s.Substring(8, 2);
            if (!IsDig(ys) || !IsDig(ms) || !IsDig(ds)) return false;
            int y = (int)DigVal(ys), m = (int)DigVal(ms), d = (int)DigVal(ds);
            if (y < 1 || m < 1 || m > 12 || d < 1 || d > Dim(y, m)) return false;
            ord = (int)ToOrd(y, m, d);
            return true;
        }

        /// <summary><c>YYYY-MM-DD</c>（ゼロ埋め必須・半角）→ 通日。形の誤り・存在しない日・0000 年は Invalid</summary>
        public static int ParseIso(string s)
        {
            if (s.Length != 10 || s[4] != '-' || s[7] != '-' || !IsDig(s.Substring(0, 4)) || !IsDig(s.Substring(5, 2))
                || !IsDig(s.Substring(8, 2)))
                throw InvalidError("YYYY-MM-DD の形ではありません", DatesCalcErrorCodes.DateFormat);
            int ord;
            if (!TryParseIso(s, out ord)) throw InvalidError("存在しない日付です", ComErrorCodes.NoSuchDate);
            return ord;
        }

        /// <summary><c>YYYY-MM</c> → 年と月（Day は 1）。形の誤り・月が 1〜12 以外は Invalid、0000 年は Range</summary>
        public static Ymd ParseYm(string s)
        {
            if (s.Length != 7 || s[4] != '-' || !IsDig(s.Substring(0, 4)) || !IsDig(s.Substring(5)))
                throw InvalidError("YYYY-MM の形ではありません", DatesCalcErrorCodes.YearMonthFormat);
            int y = (int)DigVal(s.Substring(0, 4)), m = (int)DigVal(s.Substring(5));
            if (m < 1 || m > 12) throw InvalidError("月は 1〜12 です", DatesCalcErrorCodes.BadMonth);
            if (y < 1) throw RangeError();
            return new Ymd(y, m, 1);
        }

        /// <summary>年月 → <c>YYYY-MM</c></summary>
        public static string FmtYm(int y, int m)
        {
            return Pad(y, 4) + "-" + Pad(m, 2);
        }

        /// <summary>年月に k か月を足す（結果の年が 1〜9999 の外なら Range。Day は 1）</summary>
        public static Ymd YmAdd(int y, int m, long k)
        {
            long t = (long)y * 12 + (m - 1) + k;
            long y2 = FloorDiv(t, 12);
            int m2 = (int)FloorMod(t, 12) + 1;
            if (y2 < 1 || y2 > 9999) throw RangeError();
            return new Ymd((int)y2, m2, 1);
        }

        /// <summary>年が 1〜9999 か確かめる（外なら Range）</summary>
        public static void NeedYear(long y)
        {
            if (y < 1 || y > 9999) throw RangeError("年は 1〜9999 です", DatesErrorCodes.YearOutOfRange);
        }

        /// <summary>月が 1〜12 か確かめる（外なら Invalid）</summary>
        public static void NeedMonth(int m)
        {
            if (m < 1 || m > 12) throw InvalidError("月は 1〜12 です", DatesCalcErrorCodes.BadMonth);
        }

        // ---------------------------------------------------------------- 元号

        /// <summary>通日の元号の行（1873-01-01〜2099-12-31 の外は Range）</summary>
        public static EraRow EraOfOrd(long n)
        {
            if (n < WarekiMinOrd || n > WarekiMaxOrd) throw RangeError("和暦は 1873-01-01〜2099-12-31 だけです", DatesErrorCodes.WarekiOutOfRange);
            for (int i = EraTable.Length - 1; i >= 1; i--)
            {
                if (n >= EraTable[i].Start) return EraTable[i];
            }
            return EraTable[0];   // WarekiMinOrd（1873-01-01）以後はどの日も明治以降
        }

        /// <summary>通日の元号の年（元年は 1）</summary>
        public static int EraYearOf(long n)
        {
            EraRow e = EraOfOrd(n);
            return FromOrd(n).Year - FromOrd(e.Start).Year + 1;
        }

        // ---------------------------------------------------------------- 祝日（既存の日付モジュールの表。範囲外は Range）

        private static readonly Dictionary<int, string> HolCache = new Dictionary<int, string>();

        /// <summary>祝日の名前。祝日でなければ null。1955〜2099 年の外は Range</summary>
        public static string HolidayName(long n)
        {
            int key = (int)n;
            lock (HolCache)
            {
                string cached;
                if (HolCache.TryGetValue(key, out cached)) return cached;
            }
            Ymd p = FromOrd(n);
            if (p.Year < HolMin || p.Year > HolMax) throw RangeError("祝日は 1955〜2099 年だけです", DatesErrorCodes.HolidayYearOutOfRange);
            string name = Holidays.NameOf(new DateTime(p.Year, p.Month, p.Day));
            lock (HolCache)
            {
                if (HolCache.Count > 20000) HolCache.Clear();
                HolCache[key] = name;
            }
            return name;
        }
    }
}
