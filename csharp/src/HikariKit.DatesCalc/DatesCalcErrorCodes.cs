namespace MileageTechno.HikariKit.DatesCalc
{
    /// <summary>日付の計算のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DatesCalcErrorCodes
    {
        /// <summary>日付が YYYY-MM-DD の形ではありません</summary>
        public const string DateFormat = "HK-CALC-0001";

        /// <summary>年月が YYYY-MM の形ではありません</summary>
        public const string YearMonthFormat = "HK-CALC-0002";

        /// <summary>月が 1〜12 の外です</summary>
        public const string BadMonth = "HK-CALC-0003";

        /// <summary>年度の始まりの月が 1〜12 の外です</summary>
        public const string BadFiscalStartMonth = "HK-CALC-0004";

        /// <summary>何番目か、曜日の指定が不正です</summary>
        public const string BadNthOrWeekday = "HK-CALC-0005";

        /// <summary>その月に該当の曜日がありません</summary>
        public const string NoSuchWeekdayInMonth = "HK-CALC-0006";

        /// <summary>終了日が開始日より前です</summary>
        public const string EndBeforeStart = "HK-CALC-0007";

        /// <summary>期間の始めが終わりより後です</summary>
        public const string PeriodReversed = "HK-CALC-0008";

        /// <summary>一覧が 3,700 個を超えます</summary>
        public const string ListTooLong = "HK-CALC-0009";

        /// <summary>曜日の組み合わせが 1〜127 の外です</summary>
        public const string BadWeekdayMask = "HK-CALC-0010";

        /// <summary>元号の名前か年が不正です</summary>
        public const string BadEraNameOrYear = "HK-CALC-0011";

        /// <summary>その元号にない年です</summary>
        public const string NoSuchEraYear = "HK-CALC-0012";

        /// <summary>決まった桁数の半角数字ではありません</summary>
        public const string CodeDigits = "HK-CALC-0013";

        /// <summary>元号の番号か年が不正です</summary>
        public const string BadEraNumberOrYear = "HK-CALC-0014";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookCalcWeekday = "date,style=|HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookCalcWeekdayName = "date,style=|HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookCalcIsWeekend = "date|HK-COM-0002=0";
        internal const string LookCalcNextWeekday = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
        internal const string LookCalcPrevWeekday = "date,weekday=,include=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
        internal const string LookCalcNthWeekday = "year=,month=,n=,weekday=|HK-CALC-0003=1 HK-CALC-0005=2.3 HK-DATE-0011=0";
        internal const string LookCalcAddDays = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1";
        internal const string LookCalcAddWeeks = "date,n=|HK-COM-0002=0 HK-DATE-0002=0.1";
        internal const string LookCalcAddMonths = "date,n=,end_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0002=0.1";
        internal const string LookCalcAddYears = "date,n=,leap_mode=|HK-COM-0001=2 HK-COM-0002=0 HK-DATE-0011=0.1";
        internal const string LookCalcAddYmd = "date,years=,months=,days=,end_mode=|HK-COM-0001=4 HK-COM-0002=0 HK-DATE-0002=0.1.2.3";
        internal const string LookCalcDiffDays = "from,to|HK-COM-0002=0.1";
        internal const string LookCalcDiffWeeks = "from,to|HK-COM-0002=0.1";
        internal const string LookCalcDiffMonths = "from,to|HK-COM-0002=0.1";
        internal const string LookCalcDiffYears = "from,to|HK-COM-0002=0.1";
        internal const string LookCalcDiffYmd = "from,to|HK-CALC-0007=0.1 HK-COM-0002=0.1";
        internal const string LookCalcFirstOfMonth = "date|HK-COM-0002=0";
        internal const string LookCalcEndOfMonth = "date|HK-COM-0002=0";
        internal const string LookCalcDaysInMonth = "year=,month=|HK-CALC-0003=1 HK-DATE-0011=0";
        internal const string LookCalcIsLeapYear = "year=|HK-DATE-0011=0";
        internal const string LookCalcDayOfYear = "date|HK-COM-0002=0";
        internal const string LookCalcAddYearMonth = "ym,n=|HK-CALC-0002=0 HK-DATE-0002=1";
        internal const string LookCalcDiffYearMonth = "from_ym,to_ym|HK-CALC-0002=0.1";
        internal const string LookCalcListYearMonths = "from_ym,to_ym|HK-CALC-0002=0.1";
        internal const string LookCalcWeekStart = "date,start=|HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookCalcWeekEnd = "date,start=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0002=0";
        internal const string LookCalcIsoWeek = "date|HK-COM-0002=0";
        internal const string LookCalcIsoWeekYear = "date|HK-COM-0002=0";
        internal const string LookCalcWeekOfMonth = "date,start=|HK-COM-0001=1 HK-COM-0002=0";
        internal const string LookCalcFiscalYear = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
        internal const string LookCalcFiscalYearStart = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0";
        internal const string LookCalcFiscalYearEnd = "fiscal_year=,start_month=|HK-CALC-0004=1 HK-DATE-0011=0";
        internal const string LookCalcFiscalQuarter = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
        internal const string LookCalcQuarterStart = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
        internal const string LookCalcQuarterEnd = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0 HK-DATE-0002=0";
        internal const string LookCalcFiscalHalf = "date,start_month=|HK-CALC-0004=1 HK-COM-0002=0";
        internal const string LookCalcOverlaps = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3";
        internal const string LookCalcOverlapDays = "a_from,a_to,b_from,b_to|HK-CALC-0008=0.1.2.3 HK-COM-0002=0.1.2.3";
        internal const string LookCalcListDays = "from,to,weekdays=|HK-CALC-0009=0.1 HK-CALC-0010=2 HK-COM-0002=0.1";
        internal const string LookWarekiEraOf = "date|HK-COM-0002=0 HK-DATE-0003=0";
        internal const string LookWarekiEraYear = "date|HK-COM-0002=0 HK-DATE-0003=0";
        internal const string LookWarekiToSeireki = "era,year=|HK-CALC-0011=0.1 HK-CALC-0012=1 HK-DATE-0003=1";
        internal const string LookWarekiYearFromCode = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
        internal const string LookWarekiFromCode = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
        internal const string LookWarekiToCode = "date,rule=|HK-COM-0001=1 HK-COM-0002=0 HK-DATE-0003=0";
        internal const string LookWarekiCodeToYmd = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
        internal const string LookWarekiYmdToCode = "text,rule=|HK-CALC-0013=0 HK-COM-0001=1";
        internal const string LookWarekiFormatWithRule = "date,style=,rule=|HK-COM-0001=1.2 HK-COM-0002=0 HK-DATE-0003=0";
        internal const string LookCalcEtoOfYear = "year=|HK-DATE-0011=0";
        internal const string LookCalcEtoOfDay = "date|HK-COM-0002=0";
        internal const string LookAgesSchoolGrade = "birth,on|HK-COM-0002=0.1 HK-DATE-0007=0.1";
    }
}
