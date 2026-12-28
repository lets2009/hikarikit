namespace MileageTechno.HikariKit.DatesCalendar
{
    /// <summary>会社のカレンダーのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DatesCalendarErrorCodes
    {
        /// <summary>定義の項目の名前が不正です</summary>
        public const string UnknownOrDuplicateName = "HK-CAL-0001";

        /// <summary>定義の項目に「=」がありません</summary>
        public const string MissingEquals = "HK-CAL-0002";

        /// <summary>base か holiday の値が不正です</summary>
        public const string BadBaseOrHoliday = "HK-CAL-0003";

        /// <summary>毎週・第何曜日の指定が不正です</summary>
        public const string BadWeeklyOrNth = "HK-CAL-0004";

        /// <summary>毎年の休みの日付が不正です</summary>
        public const string BadYearlyItem = "HK-CAL-0005";

        /// <summary>dates・work の日付の指定が不正です</summary>
        public const string BadDateItem = "HK-CAL-0006";

        /// <summary>営業時間の指定が不正です</summary>
        public const string BadHours = "HK-CAL-0007";

        /// <summary>日時が YYYY-MM-DD HH:MM の形ではありません</summary>
        public const string BadDatetime = "HK-CAL-0008";

        /// <summary>分に負の数は渡せません</summary>
        public const string NegativeMinutes = "HK-CAL-0009";

        /// <summary>3,700 日探しても営業日がありません</summary>
        public const string NoBusinessDayInLimit = "HK-CAL-0010";
    }
}
