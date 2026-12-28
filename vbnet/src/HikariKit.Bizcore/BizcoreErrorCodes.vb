Option Strict On
Option Explicit On
Option Infer On

Namespace MileageTechno.HikariKit.Bizcore

    ''' <summary>共通の部品のエラー番号。tools/gen_error_codes.py で生成。手で編集しない（正本は catalog/error-codes/）。</summary>
    Public Module BizcoreErrorCodes

        ''' <summary>答えが 64 ビットの整数に入りません</summary>
        Public Const Int64Overflow As String = "HK-BIZ-0001"

        ''' <summary>割る数が 0 以下です</summary>
        Public Const BadDivisor As String = "HK-BIZ-0002"

        ''' <summary>負の数の平方根は求められません</summary>
        Public Const NegativeSqrt As String = "HK-BIZ-0004"

        ''' <summary>整数として読めません</summary>
        Public Const NotInteger As String = "HK-BIZ-0005"

        ''' <summary>整数が決められた範囲の外です</summary>
        Public Const IntegerNotAllowed As String = "HK-BIZ-0006"

        ''' <summary>整数が大きすぎます</summary>
        Public Const IntegerTooLarge As String = "HK-BIZ-0007"

        ''' <summary>小数として読めません</summary>
        Public Const NotDecimal As String = "HK-BIZ-0008"

        ''' <summary>小数点以下の桁が多すぎます</summary>
        Public Const TooManyDecimals As String = "HK-BIZ-0009"

        ''' <summary>整数部の桁が多すぎます</summary>
        Public Const TooManyIntDigits As String = "HK-BIZ-0010"

        ''' <summary>小数の桁が多すぎます</summary>
        Public Const DecimalTooLong As String = "HK-BIZ-0011"

        ''' <summary>spec の小数の指定が不正です</summary>
        Public Const BadDecimalSpec As String = "HK-BIZ-0012"

        ''' <summary>値が大きすぎます</summary>
        Public Const ValueTooLarge As String = "HK-BIZ-0013"

        ''' <summary>件数が多すぎます</summary>
        Public Const TooManyItems As String = "HK-BIZ-0014"

        ''' <summary>表の行が多すぎます</summary>
        Public Const TooManyRows As String = "HK-BIZ-0015"

        ''' <summary>小数点以下の桁数の指定が 0〜9 の外です</summary>
        Public Const BadDigits As String = "HK-BIZ-0016"

        ''' <summary>spec の書き方が不正です</summary>
        Public Const SpecSyntax As String = "HK-BIZ-0017"

        ''' <summary>spec の名前が不正です</summary>
        Public Const SpecUnknownName As String = "HK-BIZ-0018"

        ''' <summary>spec に必要な名前がありません</summary>
        Public Const SpecMissingName As String = "HK-BIZ-0019"

    End Module

End Namespace
