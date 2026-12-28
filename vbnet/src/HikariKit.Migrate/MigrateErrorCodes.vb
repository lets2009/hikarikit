Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Migrate

    ''' <summary>データ移行の変換のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module MigrateErrorCodes

        ''' <summary>列番号の指定が不正です</summary>
        Public Const BadColumnList As String = "HK-MIG-0001"

        ''' <summary>表の行が多すぎます</summary>
        Public Const TooManyRows As String = "HK-MIG-0002"

        ''' <summary>列番号が 1 未満です</summary>
        Public Const BadColumnNumber As String = "HK-MIG-0003"

        ''' <summary>列番号が大きすぎます</summary>
        Public Const ColumnTooLarge As String = "HK-MIG-0004"

        ''' <summary>数として読めません</summary>
        Public Const NumberUnreadable As String = "HK-MIG-0005"

        ''' <summary>整数にできません</summary>
        Public Const NotWholeNumber As String = "HK-MIG-0006"

        ''' <summary>数の桁が多すぎます</summary>
        Public Const NumberTooLong As String = "HK-MIG-0007"

        ''' <summary>真偽として読めません</summary>
        Public Const BadBool As String = "HK-MIG-0008"

        ''' <summary>CP932 で表せない文字があります</summary>
        Public Const CharNotCp932 As String = "HK-MIG-0009"

        ''' <summary>文字列に不正な文字が含まれています</summary>
        Public Const SurrogateChar As String = "HK-MIG-0010"

        ''' <summary>小数点以下の桁数が多すぎます</summary>
        Public Const ScaleTooLarge As String = "HK-MIG-0011"

        ''' <summary>合計が範囲の外です</summary>
        Public Const SumOutOfRange As String = "HK-MIG-0012"

        ''' <summary>引数の指定が不正です</summary>
        Public Const BadArgument As String = "HK-MIG-0013"

        ''' <summary>指定の値が大きすぎます</summary>
        Public Const ValueTooLarge As String = "HK-MIG-0014"

        ''' <summary>DECIMAL に収まりません</summary>
        Public Const DecimalOverflow As String = "HK-MIG-0015"

        ''' <summary>整数の型に収まりません</summary>
        Public Const IntOverflow As String = "HK-MIG-0016"

        ''' <summary>文字列が上限の長さを超えます</summary>
        Public Const TextTooLong As String = "HK-MIG-0017"

        ''' <summary>変換の引数が不正です</summary>
        Public Const BadParam As String = "HK-MIG-0018"

        ''' <summary>concat は表の変換だけで使えます</summary>
        Public Const ConcatNeedsTable As String = "HK-MIG-0019"

        ''' <summary>定義の行が多すぎます</summary>
        Public Const TooManyRules As String = "HK-MIG-0020"

        ''' <summary>定義の表が空です</summary>
        Public Const EmptyDefs As String = "HK-MIG-0021"

        ''' <summary>定義の行の形が不正です</summary>
        Public Const BadDefRow As String = "HK-MIG-0022"

        ''' <summary>定義の元の列が不正です</summary>
        Public Const BadDefSource As String = "HK-MIG-0023"

        ''' <summary>桁あふれの定義の行が不正です</summary>
        Public Const BadLimitRow As String = "HK-MIG-0024"

        ''' <summary>セルの値が読み取れません</summary>
        Public Const CellUnreadable As String = "HK-MIG-0025"

    End Module

End Namespace
