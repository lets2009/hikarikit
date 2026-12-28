Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Csv

    ''' <summary>CSV・TSVのエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module CsvErrorCodes

        ''' <summary>引用符が閉じていません</summary>
        Public Const UnclosedQuote As String = "HK-CSV-0001"

        ''' <summary>閉じ引用符のあとに余計な文字があります</summary>
        Public Const TextAfterQuote As String = "HK-CSV-0002"

        ''' <summary>行が多すぎます</summary>
        Public Const TooManyRecords As String = "HK-CSV-0003"

        ''' <summary>1 件ではありません</summary>
        Public Const NotOneRecord As String = "HK-CSV-0004"

        ''' <summary>1 行ではありません</summary>
        Public Const NotOneRow As String = "HK-CSV-0005"

        ''' <summary>flags が 0〜3 の外です</summary>
        Public Const BadFlags As String = "HK-CSV-0006"

        ''' <summary>項目の数が負です</summary>
        Public Const NegativeColumnCount As String = "HK-CSV-0007"

        ''' <summary>行・列が 1 より小さいです</summary>
        Public Const RowColTooSmall As String = "HK-CSV-0008"

        ''' <summary>列が XFD（16384 列目）を超えています</summary>
        Public Const ColumnBeyondXfd As String = "HK-CSV-0009"

        ''' <summary>列名の書き方が不正です</summary>
        Public Const BadColumnName As String = "HK-CSV-0010"

        ''' <summary>列番号が 1 より小さいです</summary>
        Public Const ColumnNumberTooSmall As String = "HK-CSV-0011"

        ''' <summary>行番号が不正です</summary>
        Public Const BadRowNumber As String = "HK-CSV-0012"

        ''' <summary>行が 1048576 を超えています</summary>
        Public Const RowBeyondLimit As String = "HK-CSV-0013"

        ''' <summary>範囲の書き方が不正です</summary>
        Public Const BadRange As String = "HK-CSV-0014"

    End Module

End Namespace
