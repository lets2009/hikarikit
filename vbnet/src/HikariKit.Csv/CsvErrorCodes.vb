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

        ' エラーの文に足す引数の指定（内部用。ErrorLook.Add に渡す）
        Friend Const LookLineQuoteField As String = "input,delim=,mode=|HK-COM-0001=1.2"
        Friend Const LookLineParseRecord As String = "text,delim=|HK-COM-0001=1 HK-CSV-0001=0 HK-CSV-0004=0"
        Friend Const LookLineFormatRecord As String = "fields,delim=,mode=|HK-COM-0001=1.2 HK-CSV-0005=0"
        Friend Const LookSheetParse As String = "text,delim=,bom=|HK-COM-0001=1"
        Friend Const LookSheetFormat As String = "table,delim=,newline=,mode=,flags=|HK-COM-0001=1.2.3 HK-CSV-0006=4"
        Friend Const LookSheetRecordCount As String = "text,delim=|HK-COM-0001=1 HK-CSV-0002=0"
        Friend Const LookSheetColumnCounts As String = "text,delim=|HK-COM-0001=1"
        Friend Const LookSheetCheckColumns As String = "text,delim=,expected|HK-COM-0001=1 HK-COM-0005=2 HK-CSV-0007=2"
        Friend Const LookSheetGetCell As String = "text,delim=,row,col|HK-COM-0001=1 HK-COM-0005=2.3 HK-CSV-0008=2.3"
        Friend Const LookCellColumnToNumber As String = "name|HK-CSV-0009=0 HK-CSV-0010=0"
        Friend Const LookCellNumberToColumn As String = "n|HK-COM-0005=0 HK-CSV-0009=0 HK-CSV-0011=0"
        Friend Const LookCellParseRef As String = "ref|HK-CSV-0010=0 HK-CSV-0012=0"
        Friend Const LookCellFormatRef As String = "col,row,absolute=|HK-COM-0001=2 HK-COM-0005=0.1 HK-CSV-0009=0 HK-CSV-0011=0 HK-CSV-0012=1 HK-CSV-0013=1"
        Friend Const LookCellParseRange As String = "range|HK-CSV-0010=0 HK-CSV-0012=0 HK-CSV-0014=0"

    End Module

End Namespace
