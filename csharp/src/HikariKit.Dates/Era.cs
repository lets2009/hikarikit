using System;

namespace MileageTechno.HikariKit.Dates
{
    /// <summary>元号。数値は C 版の元号番号と同じ。</summary>
    public enum Era
    {
        /// <summary>明治（本ライブラリは 1873-01-01 = 明治6年1月1日 から扱う）</summary>
        Meiji = 1,
        /// <summary>大正</summary>
        Taisho = 2,
        /// <summary>昭和</summary>
        Showa = 3,
        /// <summary>平成</summary>
        Heisei = 4,
        /// <summary>令和</summary>
        Reiwa = 5
    }

    /// <summary>元号の名前・英字・開始日</summary>
    public static class EraExtensions
    {
        private static readonly string[] KanjiNames = { null, "明治", "大正", "昭和", "平成", "令和" };
        private static readonly char[] Letters = { '\0', 'M', 'T', 'S', 'H', 'R' };
        private static readonly DateTime[] Starts =
        {
            DateTime.MinValue,
            new DateTime(1868, 1, 25),
            new DateTime(1912, 7, 30),
            new DateTime(1926, 12, 25),
            new DateTime(1989, 1, 8),
            new DateTime(2019, 5, 1)
        };

        private static int Index(Era era)
        {
            int i = (int)era;
            if (i < 1 || i > 5)
            {
                throw new HikariKitDateException(HikariKitDateErrorKind.Invalid, "元号が不正です: " + i, ComErrorCodes.BadEnum);
            }
            return i;
        }

        /// <summary>"令和"</summary>
        public static string Kanji(this Era era) { return KanjiNames[Index(era)]; }

        /// <summary>'R'</summary>
        public static char Letter(this Era era) { return Letters[Index(era)]; }

        /// <summary>元号の始まりの日</summary>
        public static DateTime Start(this Era era) { return Starts[Index(era)]; }
    }
}
