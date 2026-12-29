namespace MileageTechno.HikariKit.Report
{
    /// <summary>帳票の組み立てのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class ReportErrorCodes
    {
        /// <summary>列番号の指定が不正です</summary>
        public const string BadColumnList = "HK-REPORT-0001";

        /// <summary>行の列数がそろっていません</summary>
        public const string RaggedRows = "HK-REPORT-0002";

        /// <summary>列がありません</summary>
        public const string NoColumns = "HK-REPORT-0003";

        /// <summary>列番号が列数を超えています</summary>
        public const string ColumnOutOfTable = "HK-REPORT-0004";

        /// <summary>キーが多すぎます</summary>
        public const string TooManyKeys = "HK-REPORT-0005";

        /// <summary>見出しの列の指定が不正です</summary>
        public const string BadLabelColumn = "HK-REPORT-0006";

        /// <summary>キーの列は合計できません</summary>
        public const string SumKeyOverlap = "HK-REPORT-0007";

        /// <summary>合計の列は 1 つです</summary>
        public const string BadSumCount = "HK-REPORT-0008";

        /// <summary>キーの数より大きい段の見出しです</summary>
        public const string BadLevelLabel = "HK-REPORT-0009";

        /// <summary>行の種類が不正です</summary>
        public const string BadRowKind = "HK-REPORT-0010";

        /// <summary>見出しの行数が多すぎます</summary>
        public const string HeadTooLarge = "HK-REPORT-0011";

        /// <summary>1 ページの行数が 1 未満です</summary>
        public const string PerPageTooSmall = "HK-REPORT-0012";

        /// <summary>1 ページの行数が多すぎます</summary>
        public const string PerPageTooLarge = "HK-REPORT-0013";

        /// <summary>件数が違います</summary>
        public const string CountMismatch = "HK-REPORT-0014";

        /// <summary>ページ番号の並びが不正です</summary>
        public const string BadPageNumbers = "HK-REPORT-0015";

        /// <summary>制御文字は幅を決められません</summary>
        public const string ControlChar = "HK-REPORT-0016";

        /// <summary>幅の指定が範囲の外です</summary>
        public const string BadWidth = "HK-REPORT-0017";

        /// <summary>幅に入りません</summary>
        public const string TextTooWide = "HK-REPORT-0018";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookBreakInsertTotals = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0006=1";
        internal const string LookBreakBreakLevels = "table,keys|HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0.1";
        internal const string LookBreakRunningTotal = "table,spec|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0 HK-REPORT-0008=1";
        internal const string LookPageBreaks = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1";
        internal const string LookPageNumbers = "kinds,per_page=,spec|HK-BIZ-0005=2 HK-BIZ-0017=2 HK-BIZ-0018=2 HK-REPORT-0010=0 HK-REPORT-0012=1 HK-REPORT-0013=1";
        internal const string LookPageCarry = "amounts,pages|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-REPORT-0014=0.1 HK-REPORT-0015=1";
        internal const string LookFormatBlankRepeats = "table,spec|HK-BIZ-0017=1 HK-BIZ-0018=1 HK-REPORT-0001=1 HK-REPORT-0002=0 HK-REPORT-0004=0";
        internal const string LookFormatDisplayWidth = "text|HK-REPORT-0016=0";
        internal const string LookFormatFit = "text,width=,align=,overflow=|HK-COM-0001=2.3 HK-REPORT-0016=0 HK-REPORT-0017=1";
        internal const string LookFormatAmount = "value,width=,neg_style=,comma=,fullwidth=|HK-BIZ-0008=0 HK-BIZ-0011=0 HK-COM-0001=2 HK-REPORT-0017=1";
    }
}
