namespace MileageTechno.HikariKit.DecimalFormat
{
    /// <summary>10 進の形式（パック・ゾーン）のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class DecimalFormatErrorCodes
    {
        /// <summary>桁数が 1〜18 の外です</summary>
        public const string BadDigitCount = "HK-DEC-0001";

        /// <summary>値が桁数に入りません</summary>
        public const string DigitsOverflow = "HK-DEC-0002";

        /// <summary>データが空です</summary>
        public const string EmptyData = "HK-DEC-0003";

        /// <summary>桁の部分が読めません</summary>
        public const string BadDigitByte = "HK-DEC-0004";

        /// <summary>符号が読めません</summary>
        public const string BadSign = "HK-DEC-0005";

        /// <summary>バイト数が多すぎます</summary>
        public const string TooManyBytes = "HK-DEC-0006";

        /// <summary>18 桁を超えます</summary>
        public const string ValueTooManyDigits = "HK-DEC-0007";

        /// <summary>バイト数が桁数と合いません</summary>
        public const string ByteLengthMismatch = "HK-DEC-0008";

        /// <summary>値が PICTURE の桁数に収まりません</summary>
        public const string PictureOverflow = "HK-DEC-0009";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookPackedEncode = "value,digits=,signed=,positive_sign=,overflow=|HK-COM-0001=3.4 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
        internal const string LookPackedDecode = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0";
        internal const string LookPackedIsValid = "data,style=,signed=|HK-COM-0001=1";
        internal const string LookZonedEncode = "value,digits=,signed=,style=,positive_sign=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
        internal const string LookZonedDecode = "data,style=,signed=|HK-COM-0001=1 HK-DEC-0003=0 HK-DEC-0004=0 HK-DEC-0005=0";
        internal const string LookZonedIsValid = "data,style=,signed=|HK-COM-0001=1";
        internal const string LookBinarySize = "digits=,table=|HK-COM-0001=1 HK-DEC-0001=0";
        internal const string LookBinaryEncode = "value,digits=,signed=,endian=,table=,overflow=|HK-COM-0001=3.4.5 HK-COM-0005=0 HK-DEC-0001=1 HK-DEC-0002=0";
        internal const string LookBinaryDecode = "data,digits=,signed=,endian=,table=,check=|HK-COM-0001=3.4 HK-DEC-0001=1 HK-DEC-0008=0";
    }
}
