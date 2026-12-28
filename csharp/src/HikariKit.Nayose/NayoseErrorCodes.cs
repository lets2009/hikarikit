namespace MileageTechno.HikariKit.Nayose
{
    /// <summary>名寄せのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class NayoseErrorCodes
    {
        /// <summary>flags が 0〜255 の外です</summary>
        public const string BadFlags = "HK-NAYOSE-0001";
    }
}
