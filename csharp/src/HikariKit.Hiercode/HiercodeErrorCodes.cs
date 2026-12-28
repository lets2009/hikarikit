namespace MileageTechno.HikariKit.Hiercode
{
    /// <summary>階層コードのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class HiercodeErrorCodes
    {
        /// <summary>段の桁数の指定が不正です</summary>
        public const string BadWidths = "HK-HCODE-0001";

        /// <summary>区切り文字の指定が不正です</summary>
        public const string BadSep = "HK-HCODE-0002";

        /// <summary>使う文字の指定が不正です</summary>
        public const string BadChars = "HK-HCODE-0003";

        /// <summary>コードが空です</summary>
        public const string CodeEmpty = "HK-HCODE-0004";

        /// <summary>コードの長さが不正です</summary>
        public const string BadCodeLength = "HK-HCODE-0005";

        /// <summary>段の数が不正です</summary>
        public const string BadLevelCount = "HK-HCODE-0006";

        /// <summary>段の書き方が不正です</summary>
        public const string BadSegment = "HK-HCODE-0007";

        /// <summary>段が 0 です</summary>
        public const string ZeroSegment = "HK-HCODE-0008";

        /// <summary>段の数が多すぎます</summary>
        public const string TooManyLevels = "HK-HCODE-0009";

        /// <summary>段の桁数に入りません</summary>
        public const string SegmentOverflow = "HK-HCODE-0010";
    }
}
