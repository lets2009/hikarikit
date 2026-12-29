namespace MileageTechno.HikariKit.Money
{
    /// <summary>金額のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    public static class MoneyErrorCodes
    {
        /// <summary>金額が扱える範囲の外です</summary>
        public const string AmountOutOfRange = "HK-MONEY-0001";

        /// <summary>税率が 0〜100 の外です</summary>
        public const string RateOutOfRange = "HK-MONEY-0002";

        /// <summary>割る数が 0 以下です</summary>
        public const string DenominatorNotPositive = "HK-MONEY-0003";

        /// <summary>漢数字・大字にできる範囲の外です</summary>
        public const string KanjiOutOfRange = "HK-MONEY-0004";

        /// <summary>領収書の金額が扱える範囲の外です</summary>
        public const string ReceiptAmountOutOfRange = "HK-MONEY-0005";

        /// <summary>表の欄が整数ではありません</summary>
        public const string CellNotInteger = "HK-MONEY-0006";

        // エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        internal const string LookTaxRound = "numerator,denominator,mode=|HK-COM-0001=2 HK-COM-0005=0 HK-MONEY-0003=1";
        internal const string LookTaxTaxOfNet = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
        internal const string LookTaxGrossOfNet = "net,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
        internal const string LookTaxTaxInGross = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
        internal const string LookTaxNetOfGross = "gross,rate=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=1";
        internal const string LookTaxInvoice = "lines,inclusive=,mode=|HK-COM-0001=2 HK-MONEY-0001=0 HK-MONEY-0002=0 HK-MONEY-0006=0";
        internal const string LookKanjiNumbersToKanji = "number|HK-MONEY-0004=0";
        internal const string LookKanjiNumbersToDaiji = "number|HK-MONEY-0004=0";
        internal const string LookKanjiNumbersReceiptAmount = "number|HK-MONEY-0005=0";
        internal const string LookKanjiNumbersWithCommas = "number|HK-COM-0005=0";
    }
}
