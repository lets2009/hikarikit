using MileageTechno.HikariKit.Bizcore;
using MileageTechno.HikariKit.DatesCalc;

namespace MileageTechno.HikariKit.Time
{
    /// <summary>日時（<c>YYYY-MM-DD HH:MM</c>）の足し引き（System.DateTime と紛れないよう ClockDateTime）。0001-01-01 00:00〜9999-12-31 23:59。関数 id は time.datetime.*。</summary>
    public static class ClockDateTime
    {
        private const long AddLimit = 10000000000L;

        private static long ParseDt(string s)
        {
            if (s.Length != 16 || s[10] != ' ' || s[13] != ':' || !TimeText.Digits(s.Substring(11, 2)) || !TimeText.Digits(s.Substring(14)))
                throw Fail.Invalid(null, "YYYY-MM-DD HH:MM の形ではありません");
            long n = DateCore.ParseIso(s.Substring(0, 10));
            long h = TimeText.Val(s.Substring(11, 2)), m = TimeText.Val(s.Substring(14));
            if (h > 23 || m > 59) throw Fail.Invalid(null, "時刻が不正です");
            return n * 1440 + h * 60 + m;
        }

        /// <summary>日時に分（負も可）を足す。0001-01-01 00:00〜9999-12-31 23:59 の外、または分の絶対値が 10^10 を超えたら !RANGE</summary>
        public static string AddMinutes(string datetimeText, long minutes)
        {
            long t = ParseDt(datetimeText);
            if (minutes > AddLimit || minutes < -AddLimit) throw Fail.Range("分が大きすぎます");
            t += minutes;
            long n = DateCore.FloorDiv(t, 1440), hm = DateCore.FloorMod(t, 1440);
            if (n < DateCore.MinOrd || n > DateCore.MaxOrd) throw Fail.Range("日時が範囲の外です");
            return DateCore.FmtDate(n) + " " + TimeText.Pad(hm / 60, 2) + ":" + TimeText.Pad(hm % 60, 2);
        }

        /// <summary>2 つの日時の間の分（終了 − 開始。終了が前なら負）</summary>
        public static long DiffMinutes(string fromDatetime, string toDatetime)
        {
            long a = ParseDt(fromDatetime);
            long b = ParseDt(toDatetime);
            return b - a;
        }
    }
}
