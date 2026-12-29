namespace MileageTechno.HikariKit.Csv
{
    /// <summary>CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class CsvErrorCodes
    {
        /// <summary>引用符が閉じていません</summary>
        public const string UnclosedQuote = "HK-CSV-0001";

        /// <summary>閉じ引用符のあとに余計な文字があります</summary>
        public const string TextAfterQuote = "HK-CSV-0002";

        /// <summary>行が多すぎます</summary>
        public const string TooManyRecords = "HK-CSV-0003";

        /// <summary>1 件ではありません</summary>
        public const string NotOneRecord = "HK-CSV-0004";

        /// <summary>1 行ではありません</summary>
        public const string NotOneRow = "HK-CSV-0005";

        /// <summary>flags が 0〜3 の外です</summary>
        public const string BadFlags = "HK-CSV-0006";

        /// <summary>項目の数が負です</summary>
        public const string NegativeColumnCount = "HK-CSV-0007";

        /// <summary>行・列が 1 より小さいです</summary>
        public const string RowColTooSmall = "HK-CSV-0008";

        /// <summary>列が XFD（16384 列目）を超えています</summary>
        public const string ColumnBeyondXfd = "HK-CSV-0009";

        /// <summary>列名の書き方が不正です</summary>
        public const string BadColumnName = "HK-CSV-0010";

        /// <summary>列番号が 1 より小さいです</summary>
        public const string ColumnNumberTooSmall = "HK-CSV-0011";

        /// <summary>行番号が不正です</summary>
        public const string BadRowNumber = "HK-CSV-0012";

        /// <summary>行が 1048576 を超えています</summary>
        public const string RowBeyondLimit = "HK-CSV-0013";

        /// <summary>範囲の書き方が不正です</summary>
        public const string BadRange = "HK-CSV-0014";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookLineQuoteField = "input,delim=,mode=|HK-COM-0001=1.2";
        internal const string LookLineParseRecord = "text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0";
        internal const string LookLineFormatRecord = "fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0";
        internal const string LookSheetParse = "text,delim=,bom=|HK-COM-0001=1";
        internal const string LookSheetFormat = "table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4";
        internal const string LookSheetRecordCount = "text,delim=|HK-COM-0001=1 HK-CSV-0002=0";
        internal const string LookSheetColumnCounts = "text,delim=|HK-COM-0001=1";
        internal const string LookSheetCheckColumns = "text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2";
        internal const string LookSheetGetCell = "text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3";
        internal const string LookCellColumnToNumber = "name|HK-CSV-0009=0 HK-CSV-0010=0";
        internal const string LookCellNumberToColumn = "n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0";
        internal const string LookCellParseRef = "ref|HK-CSV-0010=0 HK-CSV-0012=0";
        internal const string LookCellFormatRef = "col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1";
        internal const string LookCellParseRange = "range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0";
    }
}
