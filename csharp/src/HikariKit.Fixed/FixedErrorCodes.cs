namespace MileageTechno.HikariKit.Fixed
{
    /// <summary>固定長のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class FixedErrorCodes
    {
        /// <summary>CP932 に無い文字があります</summary>
        public const string CharNotInCp932 = "HK-FIXED-0001";

        /// <summary>幅が小さすぎます</summary>
        public const string BadWidth = "HK-FIXED-0002";

        /// <summary>幅が大きすぎます</summary>
        public const string WidthTooLarge = "HK-FIXED-0003";

        /// <summary>埋め文字が 1 文字ではありません</summary>
        public const string BadFillLength = "HK-FIXED-0004";

        /// <summary>埋め文字が CP932 に無い文字です</summary>
        public const string FillNotInCp932 = "HK-FIXED-0005";

        /// <summary>値が幅・項目の長さを超えています</summary>
        public const string ValueTooLong = "HK-FIXED-0006";

        /// <summary>数の桁があふれます</summary>
        public const string DigitsOverflow = "HK-FIXED-0007";

        /// <summary>負の数は書けません</summary>
        public const string NegativeNotAllowed = "HK-FIXED-0008";

        /// <summary>項目の定義が空です</summary>
        public const string SpecEmpty = "HK-FIXED-0009";

        /// <summary>項目が多すぎます</summary>
        public const string TooManyFields = "HK-FIXED-0010";

        /// <summary>項目の定義が不正です</summary>
        public const string BadFieldDefinition = "HK-FIXED-0011";

        /// <summary>レコードが長すぎます</summary>
        public const string RecordTooLong = "HK-FIXED-0012";

        /// <summary>CP932 として読めません</summary>
        public const string BadCp932Bytes = "HK-FIXED-0013";

        /// <summary>項目の中身が種類と合いません</summary>
        public const string FieldKindMismatch = "HK-FIXED-0014";

        /// <summary>数字の項目が数字ではありません</summary>
        public const string NotANumber = "HK-FIXED-0015";

        /// <summary>レコードの長さが定義と違います</summary>
        public const string RecordLengthMismatch = "HK-FIXED-0016";

        /// <summary>値が項目の種類に合いません</summary>
        public const string ValueKindMismatch = "HK-FIXED-0017";

        /// <summary>数字の項目の値が数字ではありません</summary>
        public const string ValueNotANumber = "HK-FIXED-0018";

        /// <summary>項目の名前が定義と合いません</summary>
        public const string FieldNameMismatch = "HK-FIXED-0019";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookWidthByteLength = "input,other=|HK-COM-0001=1 HK-FIXED-0001=0";
        internal const string LookWidthFits = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1";
        internal const string LookWidthTruncate = "input,width,other=|HK-COM-0001=2 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1";
        internal const string LookPadLjust = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2";
        internal const string LookPadRjust = "input,width,fill,overflow=,other=|HK-COM-0001=3.4 HK-COM-0005=1 HK-FIXED-0001=0 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0004=2 HK-FIXED-0005=2";
        internal const string LookPadZeroPad = "n,width,sign=|HK-COM-0001=2 HK-COM-0005=0.1 HK-FIXED-0002=1 HK-FIXED-0003=1 HK-FIXED-0007=0 HK-FIXED-0008=0";
        internal const string LookRecordRecordLength = "spec|HK-FIXED-0009=0 HK-FIXED-0011=0";
        internal const string LookRecordSplit = "line,spec|HK-FIXED-0001=0 HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0015=0 HK-FIXED-0016=0";
        internal const string LookRecordSplitHex = "data,spec|HK-FIXED-0009=1 HK-FIXED-0011=1 HK-FIXED-0013=0 HK-FIXED-0015=0 HK-FIXED-0016=0";
        internal const string LookRecordJoinHex = "spec,fields|HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1";
        internal const string LookRecordJoin = "spec,fields|HK-FIXED-0006=1 HK-FIXED-0007=1 HK-FIXED-0009=0 HK-FIXED-0011=0 HK-FIXED-0017=1 HK-FIXED-0018=1 HK-FIXED-0019=1";
    }
}
