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

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookCalendarNormalize = "calendar|HK-CAL-0001=0 HK-CAL-0004=0";
        internal const string LookCalendarIsBusinessDay = "date,calendar|HK-CAL-0001=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0";
        internal const string LookCalendarClosedReason = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0006=1 HK-COM-0002=0 HK-DATE-0001=0";
        internal const string LookCalendarNextBusinessDay = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0";
        internal const string LookCalendarPrevBusinessDay = "date,calendar|HK-CAL-0001=1 HK-CAL-0003=1 HK-CAL-0004=1 HK-COM-0002=0 HK-DATE-0001=0 HK-DATE-0002=0";
        internal const string LookCalendarAddBusinessDays = "date,n=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0 HK-DATE-0001=0.1 HK-DATE-0002=0";
        internal const string LookCalendarAdjust = "date,mode=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0001=0";
        internal const string LookCalendarCountBusinessDays = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-COM-0002=0.1 HK-DATE-0001=0.1";
        internal const string LookCalendarListBusinessDays = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0";
        internal const string LookCalendarListClosedDays = "from,to,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0009=0.1 HK-COM-0002=0.1 HK-DATE-0001=0";
        internal const string LookCalendarBusinessDaysInMonth = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0";
        internal const string LookCalendarNthBusinessDay = "year=,month=,n=,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0004=3 HK-CALC-0003=1 HK-DATE-0010=2 HK-DATE-0011=0 HK-DATE-0012=2";
        internal const string LookCalendarLastBusinessDay = "year=,month=,calendar|HK-CAL-0001=2 HK-CAL-0003=2 HK-CAL-0004=2 HK-CALC-0003=1 HK-DATE-0011=0";
        internal const string LookCalendarAddBusinessMinutes = "datetime,minutes=,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0 HK-CAL-0009=1 HK-CALC-0001=0 HK-DATE-0001=1";
        internal const string LookCalendarBusinessMinutesBetween = "from,to,hours,calendar|HK-CAL-0001=3 HK-CAL-0003=3 HK-CAL-0007=2 HK-CAL-0008=0.1 HK-CALC-0001=0.1";
        internal const string LookHolidaysListYear = "year=|HK-DATE-0001=0";
        internal const string LookHolidaysListRange = "from,to|HK-COM-0002=0.1 HK-DATE-0001=0.1";
        internal const string LookHolidaysNextHoliday = "date|HK-COM-0002=0 HK-DATE-0001=0";
    }
}
