namespace MileageTechno.HikariKit.Migrate
{
    /// <summary>データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class MigrateErrorCodes
    {
        /// <summary>列番号の指定が不正です</summary>
        public const string BadColumnList = "HK-MIG-0001";

        /// <summary>表の行が多すぎます</summary>
        public const string TooManyRows = "HK-MIG-0002";

        /// <summary>列番号が 1 未満です</summary>
        public const string BadColumnNumber = "HK-MIG-0003";

        /// <summary>列番号が大きすぎます</summary>
        public const string ColumnTooLarge = "HK-MIG-0004";

        /// <summary>数として読めません</summary>
        public const string NumberUnreadable = "HK-MIG-0005";

        /// <summary>整数にできません</summary>
        public const string NotWholeNumber = "HK-MIG-0006";

        /// <summary>数の桁が多すぎます</summary>
        public const string NumberTooLong = "HK-MIG-0007";

        /// <summary>真偽として読めません</summary>
        public const string BadBool = "HK-MIG-0008";

        /// <summary>CP932 で表せない文字があります</summary>
        public const string CharNotCp932 = "HK-MIG-0009";

        /// <summary>文字列に不正な文字が含まれています</summary>
        public const string SurrogateChar = "HK-MIG-0010";

        /// <summary>小数点以下の桁数が多すぎます</summary>
        public const string ScaleTooLarge = "HK-MIG-0011";

        /// <summary>合計が範囲の外です</summary>
        public const string SumOutOfRange = "HK-MIG-0012";

        /// <summary>引数の指定が不正です</summary>
        public const string BadArgument = "HK-MIG-0013";

        /// <summary>指定の値が大きすぎます</summary>
        public const string ValueTooLarge = "HK-MIG-0014";

        /// <summary>DECIMAL に収まりません</summary>
        public const string DecimalOverflow = "HK-MIG-0015";

        /// <summary>整数の型に収まりません</summary>
        public const string IntOverflow = "HK-MIG-0016";

        /// <summary>文字列が上限の長さを超えます</summary>
        public const string TextTooLong = "HK-MIG-0017";

        /// <summary>変換の引数が不正です</summary>
        public const string BadParam = "HK-MIG-0018";

        /// <summary>concat は表の変換だけで使えます</summary>
        public const string ConcatNeedsTable = "HK-MIG-0019";

        /// <summary>定義の行が多すぎます</summary>
        public const string TooManyRules = "HK-MIG-0020";

        /// <summary>定義の表が空です</summary>
        public const string EmptyDefs = "HK-MIG-0021";

        /// <summary>定義の行の形が不正です</summary>
        public const string BadDefRow = "HK-MIG-0022";

        /// <summary>定義の元の列が不正です</summary>
        public const string BadDefSource = "HK-MIG-0023";

        /// <summary>桁あふれの定義の行が不正です</summary>
        public const string BadLimitRow = "HK-MIG-0024";

        /// <summary>セルの値が読み取れません</summary>
        public const string CellUnreadable = "HK-MIG-0025";
    }
}
