Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Tsugo

    ''' <summary>突合のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module TsugoErrorCodes

        ''' <summary>spec の書き方が不正です</summary>
        Public Const SpecSyntax As String = "HK-TSUGO-0001"

        ''' <summary>spec の名前が不正です</summary>
        Public Const BadSpecName As String = "HK-TSUGO-0002"

        ''' <summary>spec に key がありません</summary>
        Public Const MissingKey As String = "HK-TSUGO-0003"

        ''' <summary>key の列の組が不正です</summary>
        Public Const BadKey As String = "HK-TSUGO-0004"

        ''' <summary>cmp の指定が不正です</summary>
        Public Const BadCmp As String = "HK-TSUGO-0005"

        ''' <summary>norm が 0〜255 の外です</summary>
        Public Const BadNorm As String = "HK-TSUGO-0006"

        ''' <summary>match が不正です</summary>
        Public Const BadMatchMode As String = "HK-TSUGO-0007"

        ''' <summary>列の番号が表の幅を超えています</summary>
        Public Const ColumnBeyondWidth As String = "HK-TSUGO-0008"

        ''' <summary>状態が不正です</summary>
        Public Const BadStatus As String = "HK-TSUGO-0009"

        ''' <summary>組み合わせ探索の spec が不正です</summary>
        Public Const BadFindSpec As String = "HK-TSUGO-0010"

        ''' <summary>max が 100 を超えています</summary>
        Public Const MaxTooLarge As String = "HK-TSUGO-0011"

        ''' <summary>金額が範囲の外です</summary>
        Public Const AmountOutOfRange As String = "HK-TSUGO-0012"

    End Module

End Namespace
