namespace MileageTechno.HikariKit.Text
{
    /// <summary>文字のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class TextErrorCodes
    {
        /// <summary>全銀フォーマットで使えない文字です</summary>
        public const string CharNotZengin = "HK-TEXT-0001";

        /// <summary>同じ種類の略語が 2 回あります</summary>
        public const string DuplicateAbbreviation = "HK-TEXT-0002";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookZenginToZengin = "input,ext=|HK-TEXT-0001=0";
        internal const string LookZenginToZenginBytes = "input,ext=|HK-TEXT-0001=0";
        internal const string LookZenginAccountName = "input,ext=|HK-TEXT-0001=0 HK-TEXT-0002=0";
    }
}
