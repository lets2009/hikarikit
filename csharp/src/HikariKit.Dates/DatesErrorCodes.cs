namespace MileageTechno.HikariKit.Dates
{
    /// <summary>日付・暦のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DatesErrorCodes
    {
        /// <summary>祝日の表にない年です</summary>
        public const string HolidayYearOutOfRange = "HK-DATE-0001";

        /// <summary>日付が扱える範囲の外です</summary>
        public const string DateOutOfRange = "HK-DATE-0002";

        /// <summary>和暦で扱えない年です</summary>
        public const string WarekiOutOfRange = "HK-DATE-0003";

        /// <summary>その元号の期間にない日です</summary>
        public const string OutsideEra = "HK-DATE-0004";

        /// <summary>和暦の年が不正です</summary>
        public const string BadEraYear = "HK-DATE-0005";

        /// <summary>和暦として読めません</summary>
        public const string WarekiUnreadable = "HK-DATE-0006";

        /// <summary>基準日が生年月日より前です</summary>
        public const string BaseBeforeBirth = "HK-DATE-0007";

        /// <summary>営業日が見つかりません</summary>
        public const string NoBusinessDay = "HK-DATE-0008";

        /// <summary>締め日・支払日の指定が不正です</summary>
        public const string BadPaymentTerms = "HK-DATE-0009";

        /// <summary>何番目か、月の指定が不正です</summary>
        public const string BadNthOrMonth = "HK-DATE-0010";

        /// <summary>年が 1〜9999 の外です</summary>
        public const string YearOutOfRange = "HK-DATE-0011";

        /// <summary>その月に、指定した番目の営業日はありません</summary>
        public const string NotEnoughBusinessDays = "HK-DATE-0012";
    }
}
