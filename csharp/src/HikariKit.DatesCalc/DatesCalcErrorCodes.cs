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
    }
}
