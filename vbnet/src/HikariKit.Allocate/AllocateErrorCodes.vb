Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Allocate

    ''' <summary>按分・単価のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module AllocateErrorCodes

        ''' <summary>数量の小数点以下が 3 桁を超えています</summary>
        Public Const QtyTooManyDecimals As String = "HK-ALLOC-0001"

        ''' <summary>負の値は使えません</summary>
        Public Const NegativeValue As String = "HK-ALLOC-0002"

        ''' <summary>数量が 0 以下です</summary>
        Public Const QtyNotPositive As String = "HK-ALLOC-0003"

        ''' <summary>金額が 0 以上の整数ではありません</summary>
        Public Const AmountNotNonnegInteger As String = "HK-ALLOC-0004"

        ''' <summary>表が空です</summary>
        Public Const TableEmpty As String = "HK-ALLOC-0005"

        ''' <summary>受払の行の形が正しくありません</summary>
        Public Const BadLedgerRow As String = "HK-ALLOC-0006"

        ''' <summary>加重平均の件数・桁数が正しくありません</summary>
        Public Const WeightedArgsInvalid As String = "HK-ALLOC-0007"

        ''' <summary>数量の合計が 0 です</summary>
        Public Const QtyTotalZero As String = "HK-ALLOC-0008"

        ''' <summary>平均単価の桁数が 0〜6 の外です</summary>
        Public Const PriceScaleOutOfRange As String = "HK-ALLOC-0009"

        ''' <summary>払出が在庫より多いです</summary>
        Public Const IssueMoreThanStock As String = "HK-ALLOC-0010"

        ''' <summary>払出数量が正しくありません</summary>
        Public Const IssueQtyInvalid As String = "HK-ALLOC-0011"

        ''' <summary>値引きの率が 100 を超えています</summary>
        Public Const DiscountRateOver100 As String = "HK-ALLOC-0012"

        ''' <summary>値引きの額が正しくありません</summary>
        Public Const DiscountAmountInvalid As String = "HK-ALLOC-0013"

        ''' <summary>利益率（または桁数）が正しくありません</summary>
        Public Const MarginInvalid As String = "HK-ALLOC-0014"

        ''' <summary>値入率（または桁数）が正しくありません</summary>
        Public Const MarkupInvalid As String = "HK-ALLOC-0015"

        ''' <summary>重みが正しくありません</summary>
        Public Const WeightsInvalid As String = "HK-ALLOC-0016"

        ''' <summary>人数が 1 より小さいです</summary>
        Public Const PeopleLessThan1 As String = "HK-ALLOC-0017"

        ''' <summary>明細・値引きが正しくありません</summary>
        Public Const LinesDiscountInvalid As String = "HK-ALLOC-0018"

        ''' <summary>明細・税率が正しくありません</summary>
        Public Const LinesTaxInvalid As String = "HK-ALLOC-0019"

        ''' <summary>金額が扱える範囲の外です</summary>
        Public Const AmountOutOfRange As String = "HK-ALLOC-0020"

        ''' <summary>結果が扱える範囲の外です</summary>
        Public Const ResultOutOfRange As String = "HK-ALLOC-0021"

        ''' <summary>在庫の数量・金額が扱える範囲の外です</summary>
        Public Const StockOutOfRange As String = "HK-ALLOC-0022"

        ''' <summary>合計が扱える範囲の外です</summary>
        Public Const SumOutOfRange As String = "HK-ALLOC-0023"

        ''' <summary>調整した値が負になります</summary>
        Public Const AdjustedNegative As String = "HK-ALLOC-0024"

        ''' <summary>人数が多すぎます</summary>
        Public Const PeopleTooMany As String = "HK-ALLOC-0025"

    End Module

End Namespace
