namespace MileageTechno.HikariKit.Nayose
{
    /// <summary>名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class NayoseErrorCodes
    {
        /// <summary>flags が 0〜255 の外です</summary>
        public const string BadFlags = "HK-NAYOSE-0001";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookNayoseNormalizeText = "input,flags=|HK-NAYOSE-0001=1";
        internal const string LookNayoseNormalizeCompany = "input,flags=,corp_mode=|HK-COM-0001=2 HK-NAYOSE-0001=1";
        internal const string LookNayoseNormalizePerson = "input,flags=|HK-NAYOSE-0001=1";
        internal const string LookNayoseNormalizeKana = "input,flags=|HK-NAYOSE-0001=1";
        internal const string LookNayoseNormalizeAddress = "input,flags=|HK-NAYOSE-0001=1";
    }
}
